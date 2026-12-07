#!/usr/bin/env bash
# Starts the rehearsal VM: OVMF with Secure Boot and Microsoft's keys, this
# repository shared read-only as `repo`. See install/RUNBOOK.md.
set -euo pipefail

usage() {
  cat <<EOF
usage: $0 [--dry-run] [--resume] [--hold] [--share DIR] [ISO]

Without --resume, starts from a fresh sparse disk and a pristine copy of the
firmware variables, discarding the previous run. --resume boots the existing
disk and variables. ISO is attached as a CD-ROM. --share DIR is shared
read-only as \`share\`. --hold keeps the window on its last screen when the
guest resets or powers off. State lives in \$REHEARSAL_DIR (default /var/tmp/rehearsal).
EOF
}

dry=0 resume=0 hold=0 share= iso=
while [ $# -gt 0 ]; do
  case $1 in
    --dry-run) dry=1 ;;
    --resume) resume=1 ;;
    --hold) hold=1 ;;
    --share) share=$(realpath "$2"); shift ;;
    -h|--help) usage; exit 0 ;;
    *) iso=$(realpath -m "$1") ;;
  esac
  shift
done
[ -n "$iso" ] || [ "$resume" = 1 ] || { usage >&2; exit 2; }
[ -z "$iso" ] || [ "$dry" = 1 ] || [ -f "$iso" ] || { echo "no such ISO: $iso" >&2; exit 2; }

repo=$(realpath "$(dirname "$0")/..")
state=${REHEARSAL_DIR:-/var/tmp/rehearsal}
disk=$state/disk.qcow2 vars=$state/OVMF_VARS.fd

fd() { nix-build '<nixpkgs>' -A OVMFFull.fd --no-out-link; }
tool() { nix-build '<nixpkgs>' -A "$1" --no-out-link; }
if [ "$dry" = 1 ]; then
  ovmf=OVMF qemu=qemu nc=nc
else
  ovmf=$(fd)/FV qemu=$(tool qemu_kvm)/bin nc=$(tool netcat-openbsd)/bin/nc
fi

# Slirp carries no mDNS, so the host resolves herostratos.local and the guest
# reaches it at 10.0.2.100, which hosts/rehearsal names herostratos.local.
cmd=(
  "$qemu/qemu-system-x86_64" -enable-kvm -cpu host -smp 4 -m 4G
  -machine q35,smm=on -global driver=cfi.pflash01,property=secure,value=on
  -drive "if=pflash,format=raw,readonly=on,file=$ovmf/OVMF_CODE.ms.fd"
  -drive "if=pflash,format=raw,file=$vars"
  -drive "if=virtio,format=qcow2,discard=unmap,file=$disk"
  # The guest's sshd on the host's loopback port 10022, so commands can be pasted.
  -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:10022-:22,guestfwd=tcp:10.0.2.100:22-cmd:$nc herostratos.local 22"
  -device virtio-net-pci,netdev=n0
  -virtfs "local,path=$repo,mount_tag=repo,security_model=none,readonly=on"
)
[ -n "$share" ] && cmd+=(-virtfs "local,path=$share,mount_tag=share,security_model=none,readonly=on")
[ -n "$iso" ] && cmd+=(-drive "media=cdrom,readonly=on,file=$iso")
[ "$hold" = 1 ] && cmd+=(-no-reboot -no-shutdown)

if [ "$dry" = 1 ]; then
  printf '%q ' "${cmd[@]}"; echo
  exit 0
fi

mkdir -p "$state"
if [ "$resume" = 0 ]; then
  rm -f "$disk" "$vars"
  # Room for the layout and Ubuntu; sparse, so it costs only what is written.
  "$qemu/qemu-img" create -q -f qcow2 "$disk" 1T
  install -m 600 "$ovmf/OVMF_VARS.ms.fd" "$vars"
fi
exec "${cmd[@]}"
