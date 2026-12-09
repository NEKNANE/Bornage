import 'dart:convert';
import 'dart:typed_data';

import '../models/requisition.dart';
import '../services/geometry.dart';

/// Export .dat de la réquisition.
///
/// FORMAT PROVISOIRE : liste des bornes "numéro X Y" en Lambert Maroc,
/// séparées par des espaces, une borne par ligne (fins de ligne Windows).
/// À ajuster dès réception d'un fichier .dat exemple accepté par Cadastre web.
class DatWriter {
  static String texte(Requisition r) {
    final buf = StringBuffer();
    for (final p in Geometrie.sommets(r)) {
      buf.write('${p.numero} ${p.x.toStringAsFixed(2)} ${p.y.toStringAsFixed(2)}\r\n');
    }
    return buf.toString();
  }

  static Uint8List octets(Requisition r) => Uint8List.fromList(utf8.encode(texte(r)));
}
