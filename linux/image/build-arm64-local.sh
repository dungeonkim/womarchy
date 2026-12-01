#!/usr/bin/env bash
# Build a signed, self-contained image in a dedicated native Arch Linux ARM WSL builder.
set -euo pipefail
[[ $(uname -m) == aarch64 && $EUID != 0 ]] || { echo "Run as the builder user inside aarch64 WSL." >&2; exit 1; }
pacman-conf -r core Server | grep -Fx 'https://arm-stable-mirror.omarchy.org/aarch64/core' >/dev/null ||
  { echo "Prepare the dedicated build distro with linux/image/setup-build-distro.sh first." >&2; exit 1; }

root=$(cd "$(dirname "$0")/../.." && pwd)
dest=${1:-$root/out/arm64}
mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
work=$(mktemp -d /var/tmp/womarchy-arm64.XXXXXXXX)
trap 'rm -rf --one-file-system "$work"' EXIT
cp -r "$root/linux" "$work/linux"
keys=$work/linux/packages/womarchy-keyring
export GNUPGHOME=$work/gnupg
mkdir -m 0700 "$GNUPGHOME"
gpg --batch --passphrase '' --quick-generate-key 'Local womarchy ARM64 image' ed25519 sign 0
fpr=$(gpg --batch --with-colons --list-keys | awk -F: '$1 == "fpr" {print $10; exit}')
[[ $fpr =~ ^[A-F0-9]{40}$ ]]
gpg --armor --export "$fpr" >"$keys/womarchy.asc"
printf '%s:4:\n' "$fpr" >"$keys/womarchy-trusted"
sed -i "s/^WOMARCHY_KEY_FPR=.*/WOMARCHY_KEY_FPR=$fpr/" "$work/linux/image/omarchy-key.env"

export WOMARCHY_REPO=$work/out/repo
WOMARCHY_WORK="$work/pkgbuild" bash "$work/linux/packages/build-all.sh"
(
  cd "$WOMARCHY_REPO"
  for pkg in *.pkg.tar.zst; do gpg --batch --local-user "$fpr" --detach-sign "$pkg"; done
  repo-add -q -s -k "$fpr" womarchy.db.tar.gz ./*.pkg.tar.zst
)
# Pacstrap uses its own staging directory and only the public key. Keep the signing key out of the rootfs.
sudo env OUT="$work/out" LITE=1 bash "$work/linux/image/build-image.sh"
images=("$work"/out/*-arm64.wsl)
[[ ${#images[@]} == 1 && -f ${images[0]} ]]
cp "${images[0]}" "$dest/Omarchy-arm64.wsl.part"
mv -f "$dest/Omarchy-arm64.wsl.part" "$dest/Omarchy-arm64.wsl"
(cd "$dest" && sha256sum Omarchy-arm64.wsl >Omarchy-arm64.wsl.sha256)
echo "$dest/Omarchy-arm64.wsl"
