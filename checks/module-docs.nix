{
  lib,
  runCommand,
}: let
  types = ["nixos" "home"];
  modules = type:
    lib.attrNames (lib.filterAttrs (_: t: t == "directory") (builtins.readDir ../modules/${type}));
  check = type: ''
    printf '%s\n' ${lib.escapeShellArgs (modules type)} | sort >dirs
    sed -nE 's#^\| \./([^ |]+) .*#\1#p' ${../modules/${type}/README.md} | sort >rows

    for name in $(comm -23 dirs rows); do
      echo "modules/${type}/$name has no row in modules/${type}/README.md" >&2
      failed=1
    done
    for name in $(comm -13 dirs rows); do
      echo "modules/${type}/README.md lists ./$name, which doesn't exist (or is listed twice)" >&2
      failed=1
    done
  '';
in
  runCommand "module-docs" {} ''
    failed=0
    ${lib.concatMapStrings check types}
    if [ "$failed" -ne 0 ]; then
      exit 1
    fi
    touch $out
  ''
