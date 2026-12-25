#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${AGENTBAR_DIST_DIR:-$root/dist}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
cd "$root/Windows"
metadata_version="$(awk -F'"' '/"ProductVersion"/ { print $4; exit }' winres.json)"
version="${1:-$metadata_version}"
if [[ -z "$metadata_version" || "$version" != "$metadata_version" ]]; then
  echo 'Windows package version must match Windows/winres.json' >&2
  exit 1
fi
go generate .
go test ./...
for arch in amd64 arm64; do
  label="$arch"
  if [[ "$arch" == amd64 ]]; then label=x64; fi
  folder="$out/windows-$label"
  package="$out/agentBar-v$version-windows-$label.zip"
  mkdir -p "$folder"
  GOOS=windows GOARCH="$arch" CGO_ENABLED=0 go build -trimpath -buildvcs=false \
    -ldflags="-H=windowsgui -s -w" -o "$folder/agentBar.exe" .
  cp "$root/LICENSE" "$folder/LICENSE.txt"
  cp QUICKSTART.txt "$folder/README.txt"
  (cd "$folder" && zip -X -q - agentBar.exe LICENSE.txt README.txt > "$package")
  unzip -tq "$package"
done
(
  cd "$out"
  files=(agentBar-v"$version"-windows-{x64,arm64}.zip)
  shasum -a 256 "${files[@]}" > SHA256SUMS-windows.txt
  if [[ -f agentBar-v"$version"-macos.dmg && -f agentBar-v"$version"-macos.zip ]]; then
    shasum -a 256 agentBar-v"$version"-macos.{dmg,zip} "${files[@]}" > SHA256SUMS.txt
  fi
)
