#!/usr/bin/env bash
# Relit le fichier destiné à Google Play : identifiant, version, autorisations.
#
# Usage : verifier-aab.sh <fichier.aab> <nom de version> <numéro>
set -euo pipefail

aab="$1"
VERSION="1.18.3"
SHA256="a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29"
outil="$RUNNER_TEMP/bundletool.jar"
curl --fail --silent --show-error --location --retry 3 --output "$outil" \
  "https://github.com/google/bundletool/releases/download/$VERSION/bundletool-all-$VERSION.jar"
echo "$SHA256  $outil" | sha256sum --check

java -jar "$outil" validate --bundle="$aab" > /dev/null
lire() { java -jar "$outil" dump manifest --bundle="$aab" --xpath="$1"; }
verifier() {
  if [ "$2" != "$3" ]; then
    printf '::error::%s : attendu « %s », trouvé « %s ».\n' "$1" "$3" "$2"
    exit 1
  fi
  printf '%s : %s\n' "$1" "$2"
}
verifier "Identifiant" "$(lire /manifest/@package)" "com.aureliusdc.cotifam"
verifier "Version" "$(lire /manifest/@android:versionName)" "$2"
verifier "Numéro" "$(lire /manifest/@android:versionCode)" "$3"
verifier "Android minimum" "$(lire /manifest/uses-sdk/@android:minSdkVersion)" "24"
# La politique de confidentialité et la fiche Google Play promettent cette
# liste, sans accès à Internet. Une dépendance peut en ajouter en silence.
verifier "Autorisations" \
  "$(lire /manifest/uses-permission/@android:name | sed 's/.*\.//' | sort | xargs)" \
  "DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION POST_NOTIFICATIONS RECEIVE_BOOT_COMPLETED VIBRATE"
