#!/usr/bin/env bash
# Installe la version de Flutter du projet et vérifie son empreinte.
# Pour changer de version, modifier les deux valeurs ensemble.
set -euo pipefail

VERSION="3.50.4"
SHA256="42e2c5ae1fb14b1653570b17d5f7b30d11cc3fb412d03e695ef8150bb8abf468"

archive="$RUNNER_TEMP/flutter.tar.xz"
curl --fail --silent --show-error --location --retry 3 --output "$archive" \
  "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${VERSION}-stable.tar.xz"
echo "$SHA256  $archive" | sha256sum --check
tar --extract --xz --file "$archive" --directory "$RUNNER_TEMP"
rm "$archive"

echo "$RUNNER_TEMP/flutter/bin" >> "$GITHUB_PATH"
"$RUNNER_TEMP/flutter/bin/flutter" config --no-analytics
