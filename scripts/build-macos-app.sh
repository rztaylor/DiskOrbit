#!/bin/sh
set -eu

# Assembles DiskOrbit.app, seals it with an ad-hoc signature, and zips it.
# The Go linker signs only the bare arm64 executable, which macOS rejects once
# that executable sits inside a bundle. An ad-hoc signature repairs the bundle;
# it does not identify a publisher or replace notarisation.

if [ "$#" -ne 3 ]; then
  echo "usage: scripts/build-macos-app.sh <version-or-tag> <darwin-binary> <output-zip>" >&2
  exit 2
fi

version=${1#v}
source_binary=$2
output_archive=$3
codesign=${CODESIGN:-codesign}

[ -f "$source_binary" ] || { echo "missing macOS release binary: $source_binary" >&2; exit 1; }

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
mkdir -p "$(dirname -- "$output_archive")"
output_archive=$(CDPATH= cd -- "$(dirname -- "$output_archive")" && pwd)/$(basename -- "$output_archive")
app_workspace=$(mktemp -d "${TMPDIR:-/tmp}/diskorbit-macos-app.XXXXXX")
trap 'rm -rf "$app_workspace"' EXIT HUP INT TERM

app_directory="$app_workspace/DiskOrbit.app"
bundle_version=${version%%[-+]*}
mkdir -p "$app_directory/Contents/MacOS" "$app_directory/Contents/Resources"
cp "$source_binary" "$app_directory/Contents/MacOS/DiskOrbit"
chmod 0755 "$app_directory/Contents/MacOS/DiskOrbit"
cp "$project_root/assets/packaging/macos/diskorbit.icns" "$app_directory/Contents/Resources/diskorbit.icns"
sed "s/@VERSION@/$bundle_version/g" "$project_root/assets/packaging/macos/Info.plist" > "$app_directory/Contents/Info.plist"

"$codesign" --force --sign - "$app_directory"
(cd "$app_workspace" && zip -q -9 -r -X DiskOrbit.app.zip DiskOrbit.app)

# Verify what people will extract, not only the directory that was signed.
mkdir "$app_workspace/extracted"
unzip -q "$app_workspace/DiskOrbit.app.zip" -d "$app_workspace/extracted"
"$codesign" --verify --deep --strict "$app_workspace/extracted/DiskOrbit.app"
mv "$app_workspace/DiskOrbit.app.zip" "$output_archive"
