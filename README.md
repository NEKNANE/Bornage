# Bornage — application mobile (Android / iOS)

Digitalisation des limites d'un terrain sur le terrain, saisie des informations
de la réquisition, et export en **.dat** (Cadastre web) ou **Shapefile**.

## Fonctions du MVP
- Liste des réquisitions, stockées hors ligne sur le téléphone.
- Fiche réquisition : n°, propriétaire, commune, lieu-dit, superficie déclarée,
  zone Lambert, observations.
- Carte **satellite** (Esri World Imagery) ou plan (OpenStreetMap).
- Ajout des bornes :
  - par **toucher** sur la carte (mode activé par défaut, bouton main jaune) ;
  - sous le **réticule** central (plus précis : on déplace la carte puis « + ») ;
  - au **GPS** (moyenne de 10 positions, précision enregistrée).
- « Aller à » des coordonnées Lambert ou GPS.
- Numérotation automatique B1, B2…, annulation, suppression par appui long.
- Superficie (m² et ha a ca) calculée dans le plan Lambert Maroc.
- Export Shapefile : polygone de la réquisition + points des bornes, avec .prj
  Merchich / Lambert.
- Export .dat : **format provisoire** (`B1 X Y` par ligne), à caler sur un
  fichier exemple de Cadastre web.

## Zones Lambert Maroc
| Zone | EPSG |
|---|---|
| Nord Maroc | 26191 |
| Sud Maroc | 26192 |
| Sahara Nord | 26194 |
| Sahara Sud | 26195 |

## Installation
Prérequis : [Flutter](https://docs.flutter.dev/get-started/install) (stable),
Android Studio, et Xcode sur Mac pour iOS.

```bash
cd bornage_app
bash tool/preparer_plateformes.sh   # génère android/, ios/, web/ + permissions GPS
flutter pub get
flutter test                        # tests unitaires
flutter test integration_test       # parcours complet sur simulateur/émulateur
flutter run --dart-define=ESRI_KEY=VOTRE_CLE
```

## Fond satellite gratuit
Esri World Imagery via un compte gratuit ArcGIS Location Platform :
2 millions de tuiles offertes par mois, largement assez pour une équipe.
Créer une clé API et la passer avec `--dart-define=ESRI_KEY=...`
(ou le secret GitHub `ESRI_KEY`). Sans clé, l'app utilise le service public
d'Esri, à réserver aux essais.

## Tests iOS sans Mac
Le workflow `.github/workflows/ci.yml` (GitHub Actions) :
- lance les tests unitaires et vérifie que la version web compile ;
- démarre un **simulateur iPhone** sur un Mac GitHub, y exécute le parcours
  complet (création de réquisition, pose de 4 bornes) et garde une capture.

Installer l'app native sur un vrai iPhone demande soit un Mac avec Xcode
(compte Apple gratuit, réinstallation tous les 7 jours), soit un compte
Apple Developer (99 $/an) pour TestFlight et l'App Store.

### Permissions de localisation (ajoutées par le script)
**Android** — dans `android/app/src/main/AndroidManifest.xml`, avant `<application>` :
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

**iOS** — dans `ios/Runner/Info.plist` :
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>La position sert à relever les bornes du terrain.</string>
```

## Structure
```
lib/
  main.dart
  models/requisition.dart       Réquisition et bornes
  services/lambert.dart         WGS84 <-> Lambert Maroc (proj4)
  services/geometry.dart        Superficie, longueurs
  services/storage.dart         Stockage local (shared_preferences)
  export/shapefile_writer.dart  Écriture .shp/.shx/.dbf/.prj
  export/dat_writer.dart        Écriture .dat (provisoire)
  export/exporter.dart          Export et partage
  screens/                      Liste, fiche, carte
```

## Prochaines étapes
- Caler le format .dat sur un fichier exemple.
- Récepteur GNSS RTK externe en Bluetooth (précision centimétrique).
- Cartes hors ligne (tuiles téléchargées à l'avance).
- Déplacement d'une borne par glisser, plusieurs polygones par réquisition.
- Vérifier les paramètres Lambert avec un point géodésique connu.
