#!/bin/sh
set -eu

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_workspace=$(mktemp -d "${TMPDIR:-/tmp}/diskorbit-package-test.XXXXXX")
trap 'rm -rf "$test_workspace"' EXIT HUP INT TERM

binary_directory="$test_workspace/binaries"
desktop_directory="$test_workspace/desktop"
output_directory="$test_workspace/dist"
mkdir -p "$binary_directory" "$desktop_directory" "$output_directory"

for target in windows-amd64 windows-arm64 darwin-amd64 darwin-arm64 linux-amd64 linux-arm64; do
  platform=${target%-*}
  architecture=${target#*-}
  artifact_directory="$binary_directory/binary-$platform-$architecture"
  mkdir -p "$artifact_directory"
  if [ "$platform" = windows ]; then
    printf 'console %s\n' "$target" > "$artifact_directory/diskorbit.exe"
  else
    printf 'console %s\n' "$target" > "$artifact_directory/diskorbit"
  fi
done

for architecture in amd64 arm64; do
  artifact_directory="$desktop_directory/desktop-windows-$architecture"
  mkdir -p "$artifact_directory"
  printf 'desktop windows-%s\n' "$architecture" > "$artifact_directory/DiskOrbit.exe"
done

runtime_amd64="$test_workspace/runtime-x86_64"
runtime_arm64="$test_workspace/runtime-aarch64"
printf 'runtime amd64\n' > "$runtime_amd64"
printf 'runtime arm64\n' > "$runtime_arm64"

APPIMAGETOOL="$project_root/scripts/testdata/fake-appimagetool.sh" \
APPIMAGE_RUNTIME_AMD64="$runtime_amd64" \
APPIMAGE_RUNTIME_ARM64="$runtime_arm64" \
  "$project_root/scripts/package-artifacts.sh" \
    v1.2.3-beta.1 \
    "$binary_directory" \
    "$desktop_directory" \
    "$output_directory"

expected_files='SHA256SUMS
diskorbit_1.2.3-beta.1_darwin_amd64.tar.gz
diskorbit_1.2.3-beta.1_darwin_amd64_desktop.zip
diskorbit_1.2.3-beta.1_darwin_arm64.tar.gz
diskorbit_1.2.3-beta.1_darwin_arm64_desktop.zip
diskorbit_1.2.3-beta.1_linux_amd64.AppImage
diskorbit_1.2.3-beta.1_linux_amd64.tar.gz
diskorbit_1.2.3-beta.1_linux_arm64.AppImage
diskorbit_1.2.3-beta.1_linux_arm64.tar.gz
diskorbit_1.2.3-beta.1_windows_amd64.zip
diskorbit_1.2.3-beta.1_windows_amd64_desktop.zip
diskorbit_1.2.3-beta.1_windows_arm64.zip
diskorbit_1.2.3-beta.1_windows_arm64_desktop.zip'
actual_files=$(find "$output_directory" -maxdepth 1 -type f -exec basename {} \; | LC_ALL=C sort)
[ "$actual_files" = "$expected_files" ] || {
  echo "unexpected packaged files:" >&2
  printf '%s\n' "$actual_files" >&2
  exit 1
}

unzip -Z1 "$output_directory/diskorbit_1.2.3-beta.1_windows_amd64_desktop.zip" | grep -Fx 'DiskOrbit.exe' >/dev/null
unzip -Z1 "$output_directory/diskorbit_1.2.3-beta.1_darwin_arm64_desktop.zip" | grep -Fx 'DiskOrbit.app/Contents/MacOS/DiskOrbit' >/dev/null
unzip -Z1 "$output_directory/diskorbit_1.2.3-beta.1_darwin_arm64_desktop.zip" | grep -Fx 'DiskOrbit.app/Contents/Resources/diskorbit.icns' >/dev/null
unzip -p "$output_directory/diskorbit_1.2.3-beta.1_darwin_arm64_desktop.zip" DiskOrbit.app/Contents/Info.plist | grep -F '<string>1.2.3</string>' >/dev/null
unzip -ZTs "$output_directory/diskorbit_1.2.3-beta.1_darwin_arm64_desktop.zip" | grep -E '^-rwxr-xr-x .*DiskOrbit.app/Contents/MacOS/DiskOrbit$' >/dev/null
tar -tzf "$output_directory/diskorbit_1.2.3-beta.1_linux_amd64.tar.gz" | grep -Fx 'diskorbit' >/dev/null
[ "$(cat "$output_directory/diskorbit_1.2.3-beta.1_linux_amd64.AppImage")" = x86_64 ]
[ "$(cat "$output_directory/diskorbit_1.2.3-beta.1_linux_arm64.AppImage")" = aarch64 ]
(cd "$output_directory" && sha256sum -c SHA256SUMS >/dev/null)
