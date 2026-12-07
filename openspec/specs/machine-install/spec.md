# machine-install Specification

## Purpose

States how this machine's disk is laid out, how its operating systems boot, and
what has to be shown before the machine is reinstalled, so that a reinstall is
a rehearsed procedure rather than an improvisation on the only copy.

## Requirements

### Requirement: The disk layout is declared

The partitions, encryption and filesystems of this machine SHALL be produced
from one declaration in this repository, and the same declaration SHALL be used
for the rehearsal and for the real install, so that what was rehearsed is what
is installed.

#### Scenario: Rehearsal and install share a layout

- **WHEN** the layout is applied to the rehearsal's virtual disk and later to
  the real disk
- **THEN** both receive the same partitions, encryption and filesystems, differing
  only in the disk they are applied to, its size, and mount options that leave
  the layout unchanged

### Requirement: NixOS data is encrypted at rest

The partition holding NixOS and the operator's home SHALL be encrypted, and SHALL
be unlocked by a passphrase typed at boot.

#### Scenario: The disk is read elsewhere

- **WHEN** the disk is read by a system without the passphrase
- **THEN** neither the files nor their names on the NixOS partition are readable

### Requirement: Space is left for a second system

The layout SHALL leave a region of the disk unformatted for another operating
system's own installer, and nothing this configuration does after the install
SHALL write to that region.

#### Scenario: Ubuntu is installed afterwards

- **WHEN** Ubuntu's installer runs after NixOS is installed
- **THEN** it finds the reserved region as free space, installs into it, and
  NixOS still boots unchanged

### Requirement: Both systems boot under Secure Boot

With Secure Boot enabled, NixOS SHALL boot only boot files signed with keys the
operator holds, and Ubuntu SHALL boot through its vendor-signed loader, both
from one shared EFI partition.

#### Scenario: Choosing a system

- **WHEN** the machine starts with Secure Boot enabled
- **THEN** NixOS starts by default, Ubuntu can be chosen from NixOS's boot menu,
  and each boots

#### Scenario: A NixOS boot file is altered

- **WHEN** a NixOS kernel or initrd on the EFI partition is modified by anything
  other than a signed rebuild
- **THEN** the boot refuses it: the firmware-verified stub checks the kernel and initrd hashes

#### Scenario: NixOS is rebuilt

- **WHEN** NixOS is rebuilt and its boot files are replaced
- **THEN** Ubuntu's loader on the shared EFI partition, and its entry in NixOS's
  boot menu, are left in place

### Requirement: Firmware settings are protected

The firmware setup SHALL require a password, because without one Secure Boot can
be switched off by anyone at the machine, and the previous requirement would
protect nothing.

#### Scenario: Someone tries to disable Secure Boot

- **WHEN** the firmware setup is opened without the password
- **THEN** Secure Boot cannot be disabled and keys cannot be changed

### Requirement: Swap without hibernation

NixOS SHALL have swap for memory pressure and SHALL NOT offer hibernation. This is
accepted because suspend to memory needs no swap, and swap as large as memory
would cost a large share of the disk for a feature the operator does not use.

#### Scenario: The lid is closed

- **WHEN** the machine suspends
- **THEN** it suspends to memory, and no hibernation image is written

### Requirement: The reinstall is rehearsed first

The real disk SHALL NOT be reinstalled until a rehearsal on a virtual machine has
installed the declared layout, booted NixOS under Secure Boot, restored real
data from the backup, and installed Ubuntu beside NixOS with both booting.

#### Scenario: The rehearsal has not passed

- **WHEN** any part of the rehearsal has failed or not been run
- **THEN** the real disk is not touched

### Requirement: The wipe waits for a proven backup

The real disk SHALL NOT be wiped until every byte of the backup has been read
back from its target, a cold restore drill against that target has passed with
expectations covering every newly protected path, and this repository has been
pushed.

#### Scenario: The drill has not passed

- **WHEN** the backup has not been read back in full or the drill has failed
- **THEN** the wipe does not proceed

### Requirement: Steps only the real machine can take are explicit

Steps a virtual machine cannot rehearse SHALL each be a checked step of the
runbook, with the check stated: enrolling Secure Boot keys in the real firmware,
setting the firmware password, and confirming the target disk by its stable
identity before the layout is applied. This is accepted because the rehearsal
runs on virtual firmware and a virtual disk.

#### Scenario: The wrong disk is targeted

- **WHEN** the disk named for the layout is not the machine's internal disk
- **THEN** the confirmation step shows it, and the layout is not applied
