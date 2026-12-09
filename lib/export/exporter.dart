import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../models/requisition.dart';
import '../services/geometry.dart';
import '../services/lambert.dart';
import 'dat_writer.dart';
import 'shapefile_writer.dart';

/// Construit les fichiers en mémoire puis les partage (fonctionne sur
/// Android, iOS et navigateur).
class Exporter {
  static String nomFichier(Requisition r) {
    final n = r.numero.trim().isEmpty ? r.id.substring(0, 8) : r.numero.trim();
    return 'REQ_${n.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}';
  }

  static XFile _x(Uint8List b, String nom, String mime) =>
      XFile.fromData(b, name: nom, mimeType: mime);

  static Future<void> exporterDat(Requisition r) async {
    final nom = '${nomFichier(r)}.dat';
    await SharePlus.instance.share(ShareParams(
      files: [_x(DatWriter.octets(r), nom, 'text/plain')],
      fileNameOverrides: [nom],
      text: 'Réquisition ${r.numero} (.dat)',
    ));
  }

  /// Fichiers Shapefile : polygone de la réquisition + points des bornes.
  static Map<String, Uint8List> fichiersShapefile(Requisition r) {
    final zone = ZoneLambert.parCode(r.zoneLambert);
    final s = Geometrie.sommets(r);
    final nom = nomFichier(r);

    final poly = ShapefileWriter.ecrire(
      typeShape: ShapefileWriter.polygone,
      prjWkt: zone.esriWkt,
      champs: const [
        ChampDbf('NUM_REQ', 'C', 30),
        ChampDbf('PROPRIET', 'C', 100),
        ChampDbf('COMMUNE', 'C', 60),
        ChampDbf('LIEU_DIT', 'C', 60),
        ChampDbf('SUP_DECL', 'N', 14, 2),
        ChampDbf('SUP_CALC', 'N', 14, 2),
        ChampDbf('NB_BORNES', 'N', 5),
        ChampDbf('DATE', 'C', 10),
        ChampDbf('OBS', 'C', 254),
      ],
      entites: [
        Entite([s.map((e) => [e.x, e.y]).toList()], [
          r.numero,
          r.proprietaire,
          r.commune,
          r.lieuDit,
          r.superficieDeclaree,
          Geometrie.superficie(s),
          s.length,
          r.dateCreation.toIso8601String().substring(0, 10),
          r.observations,
        ]),
      ],
    );

    final pts = ShapefileWriter.ecrire(
      typeShape: ShapefileWriter.point,
      prjWkt: zone.esriWkt,
      champs: const [
        ChampDbf('NUM_REQ', 'C', 30),
        ChampDbf('BORNE', 'C', 10),
        ChampDbf('X', 'N', 14, 2),
        ChampDbf('Y', 'N', 14, 2),
        ChampDbf('PRECISION', 'N', 8, 2),
        ChampDbf('SOURCE', 'C', 15),
      ],
      entites: [
        for (var i = 0; i < s.length; i++)
          Entite([
            [
              [s[i].x, s[i].y]
            ]
          ], [
            r.numero,
            s[i].numero,
            s[i].x,
            s[i].y,
            r.bornes[i].precision,
            r.bornes[i].source,
          ]),
      ],
    );

    return {
      for (final e in poly.entries) '$nom.${e.key}': e.value,
      for (final e in pts.entries) '${nom}_bornes.${e.key}': e.value,
    };
  }

  static Future<void> exporterShapefile(Requisition r) async {
    final f = fichiersShapefile(r);
    await SharePlus.instance.share(ShareParams(
      files: [for (final e in f.entries) _x(e.value, e.key, 'application/octet-stream')],
      fileNameOverrides: f.keys.toList(),
      text: 'Réquisition ${r.numero} (Shapefile, ${ZoneLambert.parCode(r.zoneLambert).nom})',
    ));
  }
}
