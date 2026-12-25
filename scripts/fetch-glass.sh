#!/usr/bin/env bash
# Библиотека стекла берётся без изменений, с зафиксированного коммита
set -euo pipefail
tmp=$(mktemp -d)
git init -q "$tmp"
git -C "$tmp" fetch -q --depth 1 https://github.com/bilalgursen/liquid-glass 38ed8b9b2792e80cc6878230f395318a9c1d4d61
git -C "$tmp" checkout -q FETCH_HEAD
mkdir -p src/components
rm -rf src/components/liquid-glass
cp -r "$tmp/src/components/liquid-glass" src/components/
rm -rf "$tmp"
