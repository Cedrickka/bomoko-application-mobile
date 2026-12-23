#!/bin/bash
# Parcourt les écrans publics et échoue si l'application s'arrête.
mkdir -p captures
capture() { adb exec-out screencap -p > "captures/$1.png"; }
ID=com.bomokonamindule.app
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb logcat -c
adb shell am start -W -n $ID/.MainActivity
sleep 1; capture 0-lancement
sleep 25; capture 1-accueil
read -r L H < <(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tr x ' ')
onglet() { adb shell input tap $((L * $1 / 8)) $((H * 93 / 100)); sleep 12; capture "$2"; }
adb shell input swipe $((L / 2)) $((H * 7 / 10)) $((L / 2)) $((H / 5)) 400; sleep 4; capture 2-accueil-suite
onglet 3 3-bibliotheque
adb shell input swipe $((L / 2)) $((H * 7 / 10)) $((L / 2)) $((H / 5)) 400; sleep 6; capture 4-bibliotheque-suite
onglet 5 5-messe
onglet 7 6-mon-espace
adb logcat -d | grep -E "flutter|AndroidRuntime|FATAL" > captures/journal.txt
adb shell pidof $ID || { echo "L'application s'est arrêtée."; exit 1; }
