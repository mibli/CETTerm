#!/usr/bin/env bash
set -euo pipefail

mod=bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm

commit=$(git rev-parse HEAD)
versions=$(git tag --points-at "$commit" | sed -nE 's/^v([0-9]+\.[0-9]+\.[0-9]+)$/\1/p')
release="dist/$versions"
if [[ -z $versions || $versions == *$'\n'* ]]; then
    release="dist/"
fi

mkdir -p "$release"
stage=$(mktemp -d dist/.package.XXXXXXXX)
trap 'rm -rf -- "$stage"' EXIT

mkdir -p "$stage/$mod"
for file in init.lua config.lua execution.lua history.lua; do
    git show "$commit:$mod/$file" > "$stage/$mod/$file"
done
git show "$commit:LICENSE" > "$stage/$mod/LICENSE"

(cd "$stage" && zip -qX CETTerm.zip "$mod/"*)
mv "$stage/CETTerm.zip" "$release/CETTerm.zip"
echo "Created $release/CETTerm.zip"
