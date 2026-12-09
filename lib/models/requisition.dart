import 'package:latlong2/latlong.dart';

/// Une borne relevée sur le terrain.
class Borne {
  Borne({
    required this.numero,
    required this.lat,
    required this.lon,
    this.precision,
    this.source = 'gps',
  });

  String numero; // B1, B2...
  double lat; // WGS84
  double lon; // WGS84
  double? precision; // précision horizontale estimée (m)
  String source; // 'gps', 'carte' ou 'gnss_externe'

  LatLng get latLng => LatLng(lat, lon);

  Map<String, dynamic> toJson() => {
        'numero': numero,
        'lat': lat,
        'lon': lon,
        'precision': precision,
        'source': source,
      };

  factory Borne.fromJson(Map<String, dynamic> j) => Borne(
        numero: j['numero'] as String,
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        precision: (j['precision'] as num?)?.toDouble(),
        source: (j['source'] as String?) ?? 'gps',
      );
}

/// Une réquisition : un terrain délimité par ses bornes, avec ses attributs.
class Requisition {
  Requisition({
    required this.id,
    required this.numero,
    this.proprietaire = '',
    this.commune = '',
    this.lieuDit = '',
    this.superficieDeclaree,
    this.observations = '',
    this.zoneLambert = 'EPSG:26191',
    List<Borne>? bornes,
    DateTime? dateCreation,
  })  : bornes = bornes ?? [],
        dateCreation = dateCreation ?? DateTime.now();

  final String id;
  String numero; // n° de réquisition
  String proprietaire;
  String commune;
  String lieuDit;
  double? superficieDeclaree; // m²
  String observations;
  String zoneLambert; // code EPSG de la zone Lambert Maroc
  List<Borne> bornes;
  DateTime dateCreation;

  String prochainNumeroBorne() => 'B${bornes.length + 1}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'numero': numero,
        'proprietaire': proprietaire,
        'commune': commune,
        'lieuDit': lieuDit,
        'superficieDeclaree': superficieDeclaree,
        'observations': observations,
        'zoneLambert': zoneLambert,
        'dateCreation': dateCreation.toIso8601String(),
        'bornes': bornes.map((b) => b.toJson()).toList(),
      };

  factory Requisition.fromJson(Map<String, dynamic> j) => Requisition(
        id: j['id'] as String,
        numero: j['numero'] as String,
        proprietaire: (j['proprietaire'] as String?) ?? '',
        commune: (j['commune'] as String?) ?? '',
        lieuDit: (j['lieuDit'] as String?) ?? '',
        superficieDeclaree: (j['superficieDeclaree'] as num?)?.toDouble(),
        observations: (j['observations'] as String?) ?? '',
        zoneLambert: (j['zoneLambert'] as String?) ?? 'EPSG:26191',
        dateCreation: DateTime.tryParse(j['dateCreation'] as String? ?? ''),
        bornes: ((j['bornes'] as List?) ?? [])
            .map((b) => Borne.fromJson(Map<String, dynamic>.from(b as Map)))
            .toList(),
      );
}
