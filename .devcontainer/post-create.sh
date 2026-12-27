#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
flutter_version="$(sed -nE 's/^  flutter: *([0-9][0-9.]*).*/\1/p' "$project_dir/pubspec.yaml")"
flutter_dir=/opt/flutter

if [ -z "$flutter_version" ]; then
    echo "No exact flutter version found in pubspec.yaml" >&2
    exit 1
fi

if [ "$(git -C "$flutter_dir" describe --tags --exact-match 2>/dev/null || true)" != "$flutter_version" ]; then
    sudo rm -rf "$flutter_dir"
    sudo install -d -o "$(id -u)" -g "$(id -g)" "$flutter_dir" # Flutter writes its cache into its own directory, so the user must own it.
    git -c advice.detachedHead=false clone --depth 1 --branch "$flutter_version" https://github.com/flutter/flutter.git "$flutter_dir"
    git -C "$flutter_dir" switch -c stable
fi

export PATH="$flutter_dir/bin:$PATH"

flutter config --no-enable-android --no-enable-linux-desktop --no-enable-web
flutter precache
flutter doctor
flutter pub get --directory "$project_dir"
