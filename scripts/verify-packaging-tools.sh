#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
  echo "usage: scripts/verify-packaging-tools.sh <appimagetool> <x86_64-runtime> <aarch64-runtime>" >&2
  exit 2
fi

tool_directory=$(mktemp -d "${TMPDIR:-/tmp}/diskorbit-packaging-tools.XXXXXX")
trap 'rm -rf "$tool_directory"' EXIT HUP INT TERM

curl --fail --location --silent --show-error \
  --output "$tool_directory/appimagetool" \
  https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage
curl --fail --location --silent --show-error \
  --output "$tool_directory/runtime-x86_64" \
  https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64
curl --fail --location --silent --show-error \
  --output "$tool_directory/runtime-aarch64" \
  https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-aarch64

(cd "$tool_directory" && printf '%s  %s\n' \
  ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0 appimagetool \
  2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d runtime-x86_64 \
  00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444 runtime-aarch64 \
  | sha256sum -c -)

install -m 0755 "$tool_directory/appimagetool" "$1"
install -m 0644 "$tool_directory/runtime-x86_64" "$2"
install -m 0644 "$tool_directory/runtime-aarch64" "$3"
