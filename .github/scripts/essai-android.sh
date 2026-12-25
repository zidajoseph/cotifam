#!/usr/bin/env bash
# Lance le parcours de mobile/integration_test sur un téléphone Android simulé,
# puis vérifie que l'APK livré s'ouvre.
#
# Usage, depuis mobile/ : essai-android.sh <image système> <modèle> <dossier>
# Les deux APK doivent déjà être construits pour x86_64.
set -euo pipefail

image="$1"
modele="$2"
dossier="$3"
application="com.aureliusdc.cotifam"
apks="build/app/outputs/flutter-apk"
outils="$ANDROID_HOME/cmdline-tools/latest/bin"
mkdir -p "$dossier"

# Le simulateur est bien trop lent sans KVM.
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' |
  sudo tee /etc/udev/rules.d/99-kvm.rules > /dev/null
sudo udevadm control --reload-rules
sudo udevadm trigger --name-match=kvm

(yes || true) | "$outils/sdkmanager" --licenses > /dev/null
"$outils/sdkmanager" --install emulator platform-tools "$image" > /dev/null
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_AVD_HOME="$RUNNER_TEMP/avd"
mkdir -p "$ANDROID_AVD_HOME"
echo no | "$outils/avdmanager" create avd --name essai --package "$image" --device "$modele"
# Sans clavier physique, celui de l'écran s'affiche.
echo "hw.keyboard=no" >> "$ANDROID_AVD_HOME/essai.avd/config.ini"

emulator -avd essai -no-window -no-audio -no-boot-anim -no-snapshot \
  -gpu swiftshader_indirect -memory 3072 -cores 3 > "$dossier/simulateur.txt" 2>&1 &
simulateur=$!
taches=()
nettoyer() {
  for t in "${taches[@]}"; do kill "$t" 2> /dev/null || true; done
  kill "$simulateur" 2> /dev/null || true
}
trap nettoyer EXIT

timeout 600 bash -c '
  adb wait-for-device
  until [ "$(adb shell getprop sys.boot_completed | tr -d "\r")" = 1 ]; do sleep 3; done
'
echo "Android $(adb shell getprop ro.build.version.release), $(adb shell wm size)"
# Affiche le clavier de l'écran, même si le simulateur en déclare un autre.
adb shell settings put secure show_ime_with_hard_keyboard 1
adb logcat -c || true
adb logcat > "$dossier/journal.txt" &
taches+=($!)

capturer() { adb exec-out screencap -p > "$dossier/$1.png" < /dev/null; }

# Le test demande les gestes qu'il ne peut pas faire lui-même.
operateur() {
  adb logcat -v raw -s flutter | while read -r mot geste nom; do
    [ "$mot" = ESSAI ] || continue
    case "$geste" in
      capture) capturer "$nom" ;;
      volet) adb shell cmd statusbar expand-notifications < /dev/null || adb shell service call statusbar 1 < /dev/null ;;
      retour) adb shell input keyevent 4 < /dev/null ;;
      # Sans effet avant Android 13, qui n'a pas cette autorisation.
      autoriser) adb shell pm grant "$application" android.permission.POST_NOTIFICATIONS < /dev/null > /dev/null 2>&1 || true ;;
    esac
  done
}
operateur &
taches+=($!)

resultat=0
timeout 1500 flutter drive --profile --use-application-binary "$apks/app-profile.apk" \
  --driver test_driver/integration_test.dart \
  --target integration_test/parcours_test.dart || resultat=$?
[ "$resultat" = 0 ] || capturer "echec"
grep -o 'ESSAI mesure .*' "$dossier/journal.txt" | sed 's/^ESSAI mesure /- /' | tee "$dossier/mesures.txt" || true

# L'APK livré, avec la même construction que sur GitHub.
adb uninstall "$application" > /dev/null || true
adb install "$apks/app-release.apk"
adb shell am start -W -n "$application/.MainActivity"
sleep 15
capturer "11-apk-livre"
if [ -z "$(adb shell pidof "$application" | tr -d '\r')" ]; then
  echo "::error::L'APK livré s'est fermé tout seul."
  resultat=1
fi
if grep -A20 'FATAL EXCEPTION' "$dossier/journal.txt" | grep -A20 "$application"; then
  echo "::error::L'application s'est arrêtée brutalement."
  resultat=1
fi
exit "$resultat"
