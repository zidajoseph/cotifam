#!/usr/bin/env bash
# Affiche l'empreinte de la clé qui a signé, et refuse une clé différente de
# celle notée dans mobile/android/empreinte-cle.txt. L'empreinte est publique.
#
# Usage, depuis mobile/ : verifier-empreinte.sh <empreinte SHA-256>
set -euo pipefail

simplifier() { tr -d '[:space:]:' | tr '[:upper:]' '[:lower:]'; }
empreinte="$(printf '%s' "$1" | simplifier)"
if [ "${#empreinte}" -ne 64 ]; then
  echo "::error::L'empreinte de la signature n'a pas pu être lue."
  exit 1
fi
echo "::notice title=Empreinte de la clé::$empreinte"
if [ -f android/empreinte-cle.txt ] && [ "$empreinte" != "$(simplifier < android/empreinte-cle.txt)" ]; then
  echo "::error::La clé de signature a changé."
  exit 1
fi
