#!/usr/bin/env bash
# Report the Omarchy release only when our display recipes match this architecture's stable packages.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
listing=$(bsdtar -xOf "${1:?expected path to omarchy.db}" '*/desc' |
  awk '/^%NAME%$/ { getline; name=$0 } /^%VERSION%$/ { getline; print name, $0 }')
for pkg in aquamarine hyprland; do
  # The upstream pkgrel is distinct from womarchy's local package revision.
  recipe=$here/$pkg/PKGBUILD
  expected="$(sed -n 's/^pkgver=//p' "$recipe")-$(sed -n 's/^_upstream_pkgrel=//p' "$recipe")"
  actual=$(awk -v pkg="$pkg" '$1 == pkg {print $2}' <<<"$listing")
  [[ $actual == "$expected" ]] || {
    echo "Port the $pkg WSL patch before building: expected $expected, stable has ${actual:-no package}." >&2
    exit 1
  }
done
version=$(awk '$1 == "omarchy" {print $2}' <<<"$listing")
[[ $version =~ ^([0-9]+\.[0-9]+\.[0-9]+)-[0-9.]+$ ]] || { echo "Invalid stable omarchy version: $version" >&2; exit 1; }
echo "${BASH_REMATCH[1]}"
