#!/usr/bin/env bash
# Génère android/ et ios/ (et web/) puis ajoute les permissions de localisation.
set -euo pipefail
flutter create . --org ma.bornage --project-name bornage_app --platforms android,ios,web >/dev/null
rm -f test/widget_test.dart   # test généré par défaut, inutile

MANIFEST=android/app/src/main/AndroidManifest.xml
if ! grep -q ACCESS_FINE_LOCATION "$MANIFEST"; then
  sed -i.bak 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application#' "$MANIFEST"
  rm -f "$MANIFEST.bak"
fi

PLIST=ios/Runner/Info.plist
if ! grep -q NSLocationWhenInUseUsageDescription "$PLIST"; then
  if command -v plutil >/dev/null; then
    plutil -insert NSLocationWhenInUseUsageDescription -string "La position sert à relever les bornes du terrain." "$PLIST"
  else
    sed -i 's#<dict>#<dict>\n\t<key>NSLocationWhenInUseUsageDescription</key>\n\t<string>La position sert à relever les bornes du terrain.</string>#' "$PLIST"
  fi
fi
echo "Plateformes prêtes."
