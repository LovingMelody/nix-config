#!/usr/bin/env nix-shell
#! nix-shell -i bash
#! nix-shell -p bash nix-update
echo '[Note]: flake inputs should be updated before running this'
echo "Updating MC sources"
python3 ./modules/nixos/minecraft-server/generate-sources.py >./modules/nixos/minecraft-server/sources.json

echo "Updating Wivrn APK"
bash ./modules/nixos/vr/wivrn-unstable-apk.sh

echo "Updating CachyOS kernel patches"
bash ./modules/nixos/gaming/cachy-kernel.sh || echo "Keeping the current CachyOS kernel patches"

echo "Updating npins"
nix run nixpkgs#npins update
echo "Formatting..."
nix fmt --accept-flake-config -L
