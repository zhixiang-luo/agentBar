#!/bin/zsh
# Compile the app's real SwiftUI views with a separate, offline screenshot entry point.
set -euo pipefail
cd "$0:A:h/.."
out="${1:-$PWD/dist/macos-preview}"
mkdir -p "$out"
sources=(Sources/agentBar/**/*.swift)
sources=("${(@)sources:#*/AgentBarApp.swift}")
swiftc -parse-as-library -swift-version 5 -module-name agentBar -j 6 "$sources[@]" \
  scripts/render-preview.swift -o "$out/render-preview"
"$out/render-preview" "$out" "${@[2,-1]}"
