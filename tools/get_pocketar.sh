#!/bin/sh
# Downloads the PocketAR addon into addons/pocketar. It's ~110 MB, so it's not in git.
set -eu
cd "$(dirname "$0")/.."

# renovate: datasource=github-releases depName=doublesymmetry/pocketar
version=0.0.2

url=https://github.com/doublesymmetry/pocketar/releases/download/v$version
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/pocketar-$version.zip" "$url/pocketar-$version.zip"
curl -fsSL -o "$tmp/SHA256SUMS" "$url/SHA256SUMS"
(cd "$tmp" && sha256sum -c --ignore-missing SHA256SUMS)

rm -rf addons/pocketar
unzip -q "$tmp/pocketar-$version.zip" -d .
