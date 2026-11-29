#!/usr/bin/env bash
# Builds dist/SimpleThreat-<VERSION>.zip: only the addon folder, at the zip's top level, so players
# unzip it straight into Interface/AddOns. The TOC's "## Version:" is stamped from VERSION.
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(tr -d '[:space:]' < VERSION)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "VERSION must be MAJOR.MINOR.PATCH, got '$version'" >&2; exit 1; }

rm -rf dist && mkdir -p dist/stage
cp -R SimpleThreat dist/stage/
sed -i.bak "s/^## Version: .*/## Version: $version/" dist/stage/SimpleThreat/SimpleThreat.toc
rm dist/stage/SimpleThreat/SimpleThreat.toc.bak
(cd dist/stage && zip -qr "../SimpleThreat-$version.zip" SimpleThreat -x '*.DS_Store')
rm -rf dist/stage
echo "dist/SimpleThreat-$version.zip"
