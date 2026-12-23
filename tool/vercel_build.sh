#!/usr/bin/env bash
# Vercel has no Flutter, so download it first, then build the website.
set -euo pipefail

# The version this app is tested with. Change it on purpose, not by accident.
FLUTTER_VERSION="3.50.4"
FLUTTER_DIR="$HOME/flutter-$FLUTTER_VERSION"

# Flutter needs `find` to unpack itself, and Vercel does not promise it.
command -v find >/dev/null || dnf install -y -q findutils

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" \
    https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi
git config --global --add safe.directory "$FLUTTER_DIR"
export PATH="$FLUTTER_DIR/bin:$PATH"

flutter --disable-analytics
flutter pub get
flutter build web --release --no-web-resources-cdn
