#!/bin/sh
set -eu

source_directory=
destination=
skip_next=false
for argument do
  if [ "$skip_next" = true ]; then
    skip_next=false
    continue
  fi
  case "$argument" in
    --runtime-file) skip_next=true ;;
    --*) ;;
    *)
      if [ -z "$source_directory" ]; then
        source_directory=$argument
      else
        destination=$argument
      fi
      ;;
  esac
done

[ -n "${ARCH:-}" ] || { echo "ARCH is required" >&2; exit 1; }
[ -n "$source_directory" ] || { echo "AppDir source is required" >&2; exit 1; }
[ -n "$destination" ] || { echo "AppImage destination is required" >&2; exit 1; }
[ -x "$source_directory/AppRun" ] || { echo "AppRun is missing or not executable" >&2; exit 1; }
[ -f "$source_directory/diskorbit.desktop" ] || { echo "desktop entry is missing" >&2; exit 1; }
[ -f "$source_directory/diskorbit.png" ] || { echo "root icon is missing" >&2; exit 1; }
[ -x "$source_directory/usr/bin/diskorbit" ] || { echo "application binary is missing or not executable" >&2; exit 1; }

printf '%s\n' "$ARCH" > "$destination"
chmod 0755 "$destination"
