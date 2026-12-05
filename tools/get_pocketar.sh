#!/bin/sh
# Downloads the PocketAR addon into addons/pocketar. It's ~110 MB, so it's not in git.
set -eu
cd "$(dirname "$0")/.."

version=0.0.2
sha256=43c32931959f77fa36c48de871afd96b2f12095f7d9f50d1be33149f7a90cf4c
zip=/tmp/pocketar-$version.zip

curl -fL -o "$zip" "https://github.com/doublesymmetry/pocketar/releases/download/v$version/pocketar-$version.zip"
echo "$sha256  $zip" | sha256sum -c
rm -rf addons/pocketar
unzip -q "$zip" -d .
rm "$zip"
