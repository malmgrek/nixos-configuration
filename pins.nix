# External sources this channel-based configuration imports. Update by editing
# a tag and running `nix-prefetch-url --unpack <url>` for the new hash.
{
  disko = builtins.fetchTarball {
    url = "https://github.com/nix-community/disko/archive/refs/tags/v1.13.0.tar.gz";
    sha256 = "03jz60kw0khm1lp72q65z8gq69bfrqqbj08kw0hbiav1qh3g7p08";
  };
  lanzaboote = builtins.fetchTarball {
    url = "https://github.com/nix-community/lanzaboote/archive/refs/tags/v1.2.0.tar.gz";
    sha256 = "0syvqpi77ia1vd189658g53mqjgw7i39zym2r0g7asdjkrz0mgmj";
  };
}
