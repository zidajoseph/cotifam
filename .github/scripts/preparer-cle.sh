#!/usr/bin/env bash
# Écrit la clé de signature reçue dans $CLE là où Gradle la cherchera.
set -euo pipefail

printf '%s' "$CLE" | base64 --decode --ignore-garbage > "$RUNNER_TEMP/cotifam.jks"
echo "COTIFAM_CLE=$RUNNER_TEMP/cotifam.jks" >> "$GITHUB_ENV"
