import 'package:proj4dart/proj4dart.dart';

/// Zones Lambert Maroc (datum Merchich, ellipsoïde Clarke 1880 IGN).
class ZoneLambert {
  const ZoneLambert({
    required this.epsg,
    required this.nom,
    required this.lat0,
    required this.k0,
    required this.x0,
    required this.y0,
  });

  final String epsg;
  final String nom;
  final double lat0; // parallèle d'origine (degrés)
  final double k0; // facteur d'échelle
  final double x0; // fausse abscisse
  final double y0; // fausse ordonnée

  static const double lon0 = -5.4;

  String get proj4 =>
      '+proj=lcc +lat_1=$lat0 +lat_0=$lat0 +lon_0=$lon0 +k_0=$k0 '
      '+x_0=$x0 +y_0=$y0 +a=6378249.2 +b=6356515 '
      '+towgs84=31,146,47,0,0,0,0 +units=m +no_defs';

  /// WKT au format ESRI pour le fichier .prj du Shapefile.
  String get esriWkt => 'PROJCS["Merchich_${nom.replaceAll(' ', '_')}",'
      'GEOGCS["GCS_Merchich",DATUM["D_Merchich",'
      'SPHEROID["Clarke_1880_IGN",6378249.2,293.4660212936269]],'
      'PRIMEM["Greenwich",0.0],UNIT["Degree",0.0174532925199433]],'
      'PROJECTION["Lambert_Conformal_Conic"],'
      'PARAMETER["False_Easting",$x0],PARAMETER["False_Northing",$y0],'
      'PARAMETER["Central_Meridian",$lon0],'
      'PARAMETER["Standard_Parallel_1",$lat0],'
      'PARAMETER["Scale_Factor",$k0],'
      'PARAMETER["Latitude_Of_Origin",$lat0],UNIT["Meter",1.0]]';

  static const zones = <ZoneLambert>[
    ZoneLambert(epsg: 'EPSG:26191', nom: 'Nord Maroc', lat0: 33.3, k0: 0.999625769, x0: 500000, y0: 300000),
    ZoneLambert(epsg: 'EPSG:26192', nom: 'Sud Maroc', lat0: 29.7, k0: 0.999615596, x0: 500000, y0: 300000),
    ZoneLambert(epsg: 'EPSG:26194', nom: 'Sahara Nord', lat0: 26.1, k0: 0.999616304, x0: 1200000, y0: 400000),
    ZoneLambert(epsg: 'EPSG:26195', nom: 'Sahara Sud', lat0: 22.5, k0: 0.999616437, x0: 1500000, y0: 400000),
  ];

  static ZoneLambert parCode(String epsg) =>
      zones.firstWhere((z) => z.epsg == epsg, orElse: () => zones.first);
}

/// Conversion WGS84 (GPS) <-> Lambert Maroc.
class Lambert {
  static final _wgs84 = Projection.get('EPSG:4326')!;
  static final _cache = <String, Projection>{};

  static Projection _proj(ZoneLambert z) => _cache.putIfAbsent(
        z.epsg,
        () => Projection.get(z.epsg) ?? Projection.add(z.epsg, z.proj4),
      );

  /// Retourne (X, Y) en mètres.
  static ({double x, double y}) versLambert(double lat, double lon, ZoneLambert z) {
    final p = _wgs84.transform(_proj(z), Point(x: lon, y: lat));
    return (x: p.x, y: p.y);
  }

  static ({double lat, double lon}) versWgs84(double x, double y, ZoneLambert z) {
    final p = _proj(z).transform(_wgs84, Point(x: x, y: y));
    return (lat: p.y, lon: p.x);
  }
}
