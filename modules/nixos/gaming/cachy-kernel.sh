#!/usr/bin/env nix-shell
#! nix-shell -i bash
#! nix-shell -p bash git jaq
set -euo pipefail
INFO="./modules/nixos/gaming/cachy-kernel.json"
KERNEL="$(nix eval .#nixosConfigurations.Snow.config.boot.kernelPackages.kernel.version --raw 2>/dev/null)"
SERIES="$(cut -d. -f1,2 <<<"$KERNEL")"
# Use the latest CachyOS tag compatible with Snow’s ZFS kernel.
TAG="$(
	git ls-remote --tags --refs https://github.com/CachyOS/linux "cachyos-$SERIES*" |
		sed 's|.*refs/tags/||' |
		grep -E "^cachyos-${SERIES//./\\.}(\.[0-9]+)?-[0-9]+$" |
		sort -V |
		while read -r tag; do
			version="${tag#cachyos-}"
			version="${version%-*}"
			if [ "$(printf '%s\n' "$version" "$KERNEL" | sort -V | tail -n1)" == "$KERNEL" ]; then
				echo "$tag"
			fi
		done |
		tail -n1 || true
)"
if [ "$TAG" == "" ]; then
	echo "CachyOS has no tag for $KERNEL yet"
	exit 1
fi
if [ "$(jaq -r .tag <"$INFO")" == "$TAG" ]; then
	exit 0
fi
VERSION="${TAG#cachyos-}"
VERSION="${VERSION%-*}"
prefetch() {
	nix store prefetch-file --unpack --json "https://github.com/$1/archive/refs/tags/$2.tar.gz" | jaq -r .hash
}
STABLE_HASH="$(prefetch gregkh/linux "v$VERSION")"
CACHY_HASH="$(prefetch CachyOS/linux "$TAG")"
jaq -n --arg version "$VERSION" --arg tag "$TAG" --arg stable "$STABLE_HASH" --arg cachy "$CACHY_HASH" \
	'{version: $version, tag: $tag, stableHash: $stable, cachyHash: $cachy}' >"$INFO.tmp"
mv "$INFO.tmp" "$INFO"
