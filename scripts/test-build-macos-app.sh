#!/bin/sh
set -eu

if [ "$(uname -s)" != Darwin ]; then
  echo "skipping macOS application bundle test: codesign requires macOS"
  exit 0
fi

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_workspace=$(mktemp -d "${TMPDIR:-/tmp}/diskorbit-macos-app-test.XXXXXX")
trap 'rm -rf "$test_workspace"' EXIT HUP INT TERM

printf 'package main\n\nfunc main() {}\n' > "$test_workspace/main.go"
for architecture in amd64 arm64; do
  binary="$test_workspace/diskorbit-$architecture"
  archive="$test_workspace/$architecture/DiskOrbit.app.zip"
  extracted="$test_workspace/extracted-$architecture"
  GOCACHE="$project_root/.cache/go-build" CGO_ENABLED=0 GOOS=darwin GOARCH="$architecture" \
    go build -ldflags "-s -w" -o "$binary" "$test_workspace/main.go"

  "$project_root/scripts/build-macos-app.sh" v1.2.3-beta.1 "$binary" "$archive"

  mkdir -p "$extracted"
  unzip -q "$archive" -d "$extracted"
  codesign --verify --deep --strict "$extracted/DiskOrbit.app"
  [ -x "$extracted/DiskOrbit.app/Contents/MacOS/DiskOrbit" ]
  [ -f "$extracted/DiskOrbit.app/Contents/Resources/diskorbit.icns" ]
  plutil -extract CFBundleShortVersionString raw "$extracted/DiskOrbit.app/Contents/Info.plist" | grep -Fx '1.2.3' >/dev/null
done

if CODESIGN=false "$project_root/scripts/build-macos-app.sh" v1.2.3 \
  "$test_workspace/diskorbit-arm64" "$test_workspace/unsigned.zip" 2>/dev/null; then
  echo "macOS packaging continued after signing failed" >&2
  exit 1
fi
[ ! -e "$test_workspace/unsigned.zip" ] || {
  echo "macOS packaging published an unsigned application" >&2
  exit 1
}
