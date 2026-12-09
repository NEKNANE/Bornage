import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../export/exporter.dart';
import '../models/requisition.dart';
import '../services/geometry.dart';
import '../services/lambert.dart';
import '../services/storage.dart';
import 'formulaire_screen.dart';

/// Digitalisation des bornes sur fond satellite.
/// - Toucher la carte : ajoute une borne à l'endroit touché.
/// - Bouton "+" : ajoute une borne sous le réticule central (plus précis).
/// - Appui long sur une borne : la supprimer. Glisser n'est pas géré (MVP).
class CarteScreen extends StatefulWidget {
  const CarteScreen({super.key, required this.requisition});
  final Requisition requisition;

  @override
  State<CarteScreen> createState() => _CarteScreenState();
}

class _CarteScreenState extends State<CarteScreen> {
  final _map = MapController();
  bool _satellite = true;
  bool _modeClic = true; // ajouter une borne à chaque toucher
  Position? _position;
  StreamSubscription<Position>? _gpsSub;

  Requisition get r => widget.requisition;
  ZoneLambert get zone => ZoneLambert.parCode(r.zoneLambert);

  /// Clé gratuite ArcGIS Location Platform (2 millions de tuiles/mois offertes),
  /// passée au build : flutter run --dart-define=ESRI_KEY=xxxx
  static const _esriKey = String.fromEnvironment('ESRI_KEY');
  static const _satUrl = _esriKey == ''
      ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
      : 'https://static-map-tiles-api.arcgis.com/arcgis/rest/services/static-basemap-tiles-service/v1/arcgis/imagery/static/tile/{z}/{y}/{x}?token=$_esriKey';
  static const _osmUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  @override
  void initState() {
    super.initState();
    _demarrerGps();
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    super.dispose();
  }

  Future<void> _demarrerGps() async {
    if (!await Geolocator.isLocationServiceEnabled()) return;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
    _gpsSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
    ).listen((p) {
      final premier = _position == null;
      setState(() => _position = p);
      if (premier && r.bornes.isEmpty) {
        _map.move(LatLng(p.latitude, p.longitude), 18);
      }
    });
  }

  Future<void> _ajouter(LatLng pt, {double? precision, String source = 'carte'}) async {
    setState(() {
      r.bornes.add(Borne(
        numero: r.prochainNumeroBorne(),
        lat: pt.latitude,
        lon: pt.longitude,
        precision: precision,
        source: source,
      ));
    });
    await Storage.enregistrer(r);
  }

  Future<void> _supprimer(int i) async {
    setState(() {
      r.bornes.removeAt(i);
      for (var k = 0; k < r.bornes.length; k++) {
        r.bornes[k].numero = 'B${k + 1}';
      }
    });
    await Storage.enregistrer(r);
  }

  Future<void> _annuler() async {
    if (r.bornes.isEmpty) return;
    await _supprimer(r.bornes.length - 1);
  }

  /// Moyenne de 10 positions GPS pour réduire le bruit.
  Future<void> _borneGps() async {
    final mesures = <Position>[];
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Mesure GPS en cours (10 positions)…')));
    final c = Completer<void>();
    final sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
    ).listen((p) {
      mesures.add(p);
      if (mesures.length >= 10 && !c.isCompleted) c.complete();
    });
    await c.future.timeout(const Duration(seconds: 30), onTimeout: () {});
    await sub.cancel();
    if (mesures.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Aucune position GPS reçue.')));
      return;
    }
    final lat = mesures.map((p) => p.latitude).reduce((a, b) => a + b) / mesures.length;
    final lon = mesures.map((p) => p.longitude).reduce((a, b) => a + b) / mesures.length;
    final acc = mesures.map((p) => p.accuracy).reduce((a, b) => a + b) / mesures.length;
    await _ajouter(LatLng(lat, lon), precision: acc, source: 'gps');
    messenger.showSnackBar(SnackBar(
        content: Text('Borne ${r.bornes.last.numero} ajoutée (±${acc.toStringAsFixed(1)} m)')));
  }

  /// Se déplacer vers des coordonnées Lambert ou GPS.
  Future<void> _allerA() async {
    final xCtrl = TextEditingController();
    final yCtrl = TextEditingController();
    var lambert = true;
    final res = await showDialog<LatLng>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: const Text('Aller aux coordonnées'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Lambert')),
                ButtonSegment(value: false, label: Text('GPS')),
              ],
              selected: {lambert},
              onSelectionChanged: (s) => setD(() => lambert = s.first),
            ),
            TextField(
              controller: xCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(labelText: lambert ? 'X (m)' : 'Latitude'),
            ),
            TextField(
              controller: yCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(labelText: lambert ? 'Y (m)' : 'Longitude'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                final a = double.tryParse(xCtrl.text.replaceAll(',', '.'));
                final b = double.tryParse(yCtrl.text.replaceAll(',', '.'));
                if (a == null || b == null) return;
                if (lambert) {
                  final g = Lambert.versWgs84(a, b, zone);
                  Navigator.pop(c, LatLng(g.lat, g.lon));
                } else {
                  Navigator.pop(c, LatLng(a, b));
                }
              },
              child: const Text('Aller'),
            ),
          ],
        ),
      ),
    );
    if (res != null) _map.move(res, 19);
  }

  void _centrerGps() {
    final p = _position;
    if (p != null) _map.move(LatLng(p.latitude, p.longitude), 19);
  }

  void _exporter() {
    if (r.bornes.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Il faut au moins 3 bornes pour fermer le polygone.')));
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Exporter en .dat (Cadastre web)'),
            onTap: () {
              Navigator.pop(c);
              Exporter.exporterDat(r);
            },
          ),
          ListTile(
            leading: const Icon(Icons.layers),
            title: const Text('Exporter en Shapefile'),
            onTap: () {
              Navigator.pop(c);
              Exporter.exporterShapefile(r);
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sommets = Geometrie.sommets(r);
    final sup = Geometrie.superficie(sommets);
    final pts = r.bornes.map((b) => b.latLng).toList();
    final centre = r.bornes.isNotEmpty
        ? pts.first
        : const LatLng(33.5731, -7.5898); // Casablanca par défaut

    return Scaffold(
      appBar: AppBar(
        title: Text('Réq. ${r.numero}'),
        actions: [
          IconButton(
            tooltip: 'Informations',
            icon: const Icon(Icons.edit_note),
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => FormulaireScreen(requisition: r)));
              setState(() {});
            },
          ),
          IconButton(tooltip: 'Aller à', icon: const Icon(Icons.travel_explore), onPressed: _allerA),
          IconButton(tooltip: 'Exporter', icon: const Icon(Icons.ios_share), onPressed: _exporter),
        ],
      ),
      body: Stack(children: [
        FlutterMap(
          key: const Key('carte'),
          mapController: _map,
          options: MapOptions(
            initialCenter: centre,
            initialZoom: r.bornes.isNotEmpty ? 18 : 14,
            maxZoom: 21,
            onTap: (_, latlng) {
              if (_modeClic) _ajouter(latlng);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: _satellite ? _satUrl : _osmUrl,
              userAgentPackageName: 'ma.bornage.app',
              maxNativeZoom: 19,
              maxZoom: 21,
            ),
            if (pts.length >= 3)
              PolygonLayer(polygons: [
                Polygon(
                  points: pts,
                  color: Colors.yellow.withValues(alpha: 0.25),
                  borderColor: Colors.yellow,
                  borderStrokeWidth: 2.5,
                ),
              ])
            else if (pts.length == 2)
              PolylineLayer(polylines: [
                Polyline(points: pts, color: Colors.yellow, strokeWidth: 2.5),
              ]),
            if (_position != null)
              CircleLayer(circles: [
                CircleMarker(
                  point: LatLng(_position!.latitude, _position!.longitude),
                  radius: _position!.accuracy,
                  useRadiusInMeter: true,
                  color: Colors.blue.withValues(alpha: 0.15),
                  borderColor: Colors.blue,
                  borderStrokeWidth: 1,
                ),
              ]),
            MarkerLayer(markers: [
              if (_position != null)
                Marker(
                  point: LatLng(_position!.latitude, _position!.longitude),
                  width: 16,
                  height: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              for (var i = 0; i < r.bornes.length; i++)
                Marker(
                  point: pts[i],
                  width: 60,
                  height: 40,
                  child: GestureDetector(
                    onLongPress: () => _supprimer(i),
                    child: Column(children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                      Text(r.bornes[i].numero,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              shadows: [Shadow(blurRadius: 3)])),
                    ]),
                  ),
                ),
            ]),
          ],
        ),
        // Réticule central
        const IgnorePointer(
          child: Center(child: Icon(Icons.add, size: 36, color: Colors.white)),
        ),
        // Panneau d'information
        Positioned(
          left: 8,
          right: 8,
          bottom: 8,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${r.bornes.length} bornes  ·  ${Geometrie.formatHaACa(sup)}',
                          key: const Key('resume'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('${sup.toStringAsFixed(2)} m²  ·  ${zone.nom}'),
                      if (_position != null)
                        Text('GPS ±${_position!.accuracy.toStringAsFixed(1)} m',
                            style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(tooltip: 'Annuler la dernière borne', icon: const Icon(Icons.undo), onPressed: _annuler),
              ]),
            ),
          ),
        ),
        // Boutons latéraux
        Positioned(
          right: 8,
          top: 8,
          child: Column(children: [
            FloatingActionButton.small(
              heroTag: 'fond',
              tooltip: 'Satellite / plan',
              onPressed: () => setState(() => _satellite = !_satellite),
              child: Icon(_satellite ? Icons.map : Icons.satellite_alt),
            ),
            const SizedBox(height: 8),
            FloatingActionButton.small(
              heroTag: 'clic',
              tooltip: 'Ajout par toucher',
              backgroundColor: _modeClic ? Colors.amber : null,
              onPressed: () => setState(() => _modeClic = !_modeClic),
              child: const Icon(Icons.touch_app),
            ),
            const SizedBox(height: 8),
            FloatingActionButton.small(
              heroTag: 'centre',
              tooltip: 'Ma position',
              onPressed: _centrerGps,
              child: const Icon(Icons.my_location),
            ),
            const SizedBox(height: 8),
            FloatingActionButton.small(
              heroTag: 'gps',
              tooltip: 'Borne au GPS (moyenne)',
              onPressed: _borneGps,
              child: const Icon(Icons.gps_fixed),
            ),
            const SizedBox(height: 8),
            FloatingActionButton(
              key: const Key('btn_reticule'),
              heroTag: 'reticule',
              tooltip: 'Borne sous le réticule',
              onPressed: () => _ajouter(_map.camera.center),
              child: const Icon(Icons.add_location_alt),
            ),
          ]),
        ),
      ]),
    );
  }
}
