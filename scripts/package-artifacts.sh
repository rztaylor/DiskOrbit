#!/bin/sh
set -eu

if [ "$#" -ne 4 ]; then
  echo "usage: scripts/package-artifacts.sh <version-or-tag> <binary-directory> <desktop-directory> <output-directory>" >&2
  exit 2
fi

version=${1#v}
binary_directory=$2
desktop_directory=$3
output_directory=$4

if ! printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$'; then
  echo "invalid semantic version: $version" >&2
  exit 2
fi

mkdir -p "$output_directory"
binary_directory=$(CDPATH= cd -- "$binary_directory" && pwd)
desktop_directory=$(CDPATH= cd -- "$desktop_directory" && pwd)
output_directory=$(CDPATH= cd -- "$output_directory" && pwd)
project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
package_workspace=$(mktemp -d "${TMPDIR:-/tmp}/diskorbit-release.XXXXXX")
trap 'rm -rf "$package_workspace"' EXIT HUP INT TERM

for target in windows-amd64 windows-arm64 darwin-amd64 darwin-arm64 linux-amd64 linux-arm64; do
  platform=${target%-*}
  architecture=${target#*-}
  artifact_directory="$binary_directory/binary-$platform-$architecture"
  archive_name="diskorbit_${version}_${platform}_${architecture}"

  if [ "$platform" = windows ]; then
    source_binary="$artifact_directory/diskorbit.exe"
    [ -f "$source_binary" ] || { echo "missing release binary: $source_binary" >&2; exit 1; }
    cp "$source_binary" "$package_workspace/diskorbit.exe"
    (cd "$package_workspace" && zip -q -9 "$output_directory/$archive_name.zip" diskorbit.exe)
    rm "$package_workspace/diskorbit.exe"
  else
    source_binary="$artifact_directory/diskorbit"
    [ -f "$source_binary" ] || { echo "missing release binary: $source_binary" >&2; exit 1; }
    cp "$source_binary" "$package_workspace/diskorbit"
    chmod 0755 "$package_workspace/diskorbit"
    tar -czf "$output_directory/$archive_name.tar.gz" -C "$package_workspace" diskorbit
    rm "$package_workspace/diskorbit"
  fi
done

for architecture in amd64 arm64; do
  source_binary="$desktop_directory/desktop-windows-$architecture/DiskOrbit.exe"
  [ -f "$source_binary" ] || { echo "missing Windows desktop executable: $source_binary" >&2; exit 1; }
  cp "$source_binary" "$package_workspace/DiskOrbit.exe"
  (cd "$package_workspace" && zip -q -9 "$output_directory/diskorbit_${version}_windows_${architecture}_desktop.zip" DiskOrbit.exe)
  rm "$package_workspace/DiskOrbit.exe"
done

bundle_version=${version%%[-+]*}
for architecture in amd64 arm64; do
  source_binary="$binary_directory/binary-darwin-$architecture/diskorbit"
  app_directory="$package_workspace/DiskOrbit.app"
  mkdir -p "$app_directory/Contents/MacOS" "$app_directory/Contents/Resources"
  cp "$source_binary" "$app_directory/Contents/MacOS/DiskOrbit"
  chmod 0755 "$app_directory/Contents/MacOS/DiskOrbit"
  cp "$project_root/assets/packaging/macos/diskorbit.icns" "$app_directory/Contents/Resources/diskorbit.icns"
  sed "s/@VERSION@/$bundle_version/g" "$project_root/assets/packaging/macos/Info.plist" > "$app_directory/Contents/Info.plist"
  (cd "$package_workspace" && zip -q -9 -r "$output_directory/diskorbit_${version}_darwin_${architecture}_desktop.zip" DiskOrbit.app)
  rm -rf "$app_directory"
done

: "${APPIMAGETOOL:?APPIMAGETOOL must point to the verified appimagetool executable}"
: "${APPIMAGE_RUNTIME_AMD64:?APPIMAGE_RUNTIME_AMD64 must point to the verified x86_64 runtime}"
: "${APPIMAGE_RUNTIME_ARM64:?APPIMAGE_RUNTIME_ARM64 must point to the verified aarch64 runtime}"
[ -x "$APPIMAGETOOL" ] || { echo "appimagetool is not executable: $APPIMAGETOOL" >&2; exit 1; }
[ -f "$APPIMAGE_RUNTIME_AMD64" ] || { echo "missing x86_64 AppImage runtime: $APPIMAGE_RUNTIME_AMD64" >&2; exit 1; }
[ -f "$APPIMAGE_RUNTIME_ARM64" ] || { echo "missing aarch64 AppImage runtime: $APPIMAGE_RUNTIME_ARM64" >&2; exit 1; }

for architecture in amd64 arm64; do
  case "$architecture" in
    amd64)
      appimage_architecture=x86_64
      runtime=$APPIMAGE_RUNTIME_AMD64
      ;;
    arm64)
      appimage_architecture=aarch64
      runtime=$APPIMAGE_RUNTIME_ARM64
      ;;
  esac

  source_binary="$binary_directory/binary-linux-$architecture/diskorbit"
  app_directory="$package_workspace/DiskOrbit.AppDir"
  mkdir -p "$app_directory/usr/bin" "$app_directory/usr/share/applications" "$app_directory/usr/share/icons"
  cp "$source_binary" "$app_directory/usr/bin/diskorbit"
  chmod 0755 "$app_directory/usr/bin/diskorbit"
  cp "$project_root/assets/packaging/linux/AppRun" "$app_directory/AppRun"
  chmod 0755 "$app_directory/AppRun"
  cp "$project_root/assets/packaging/linux/diskorbit.desktop" "$app_directory/diskorbit.desktop"
  cp "$project_root/assets/packaging/linux/diskorbit.desktop" "$app_directory/usr/share/applications/diskorbit.desktop"
  cp "$project_root/assets/packaging/linux/hicolor/512x512/apps/diskorbit.png" "$app_directory/diskorbit.png"
  cp -R "$project_root/assets/packaging/linux/hicolor" "$app_directory/usr/share/icons/hicolor"

  destination="$output_directory/diskorbit_${version}_linux_${architecture}.AppImage"
  ARCH="$appimage_architecture" VERSION="$version" APPIMAGE_EXTRACT_AND_RUN=1 \
    "$APPIMAGETOOL" --no-appstream --runtime-file "$runtime" "$app_directory" "$destination"
  chmod 0755 "$destination"
  rm -rf "$app_directory"
done

(cd "$output_directory" && LC_ALL=C find . -maxdepth 1 -type f ! -name SHA256SUMS -print | sed 's|^./||' | sort | xargs sha256sum > SHA256SUMS)
(cd "$output_directory" && sha256sum -c SHA256SUMS)
