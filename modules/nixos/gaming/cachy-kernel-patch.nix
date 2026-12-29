# CachyOS publishes full kernel trees, so diff against the matching stable tag.
{
  fetchFromGitHub,
  runCommand,
}: let
  info = builtins.fromJSON (builtins.readFile ./cachy-kernel.json);
  stable = fetchFromGitHub {
    owner = "gregkh";
    repo = "linux";
    tag = "v${info.version}";
    hash = info.stableHash;
  };
  cachy = fetchFromGitHub {
    owner = "CachyOS";
    repo = "linux";
    inherit (info) tag;
    hash = info.cachyHash;
  };
in
  runCommand "${info.tag}.patch" {passthru = {inherit (info) version;};} ''
    ln -s ${stable} a
    ln -s ${cachy} b
    diff -Naur --no-dereference a/ b/ >$out || [ $? -eq 1 ]
    [ -s $out ]
  ''
