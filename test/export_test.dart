import 'dart:convert';
import 'dart:typed_data';

import 'package:bornage_app/export/dat_writer.dart';
import 'package:bornage_app/export/exporter.dart';
import 'package:bornage_app/models/requisition.dart';
import 'package:bornage_app/services/lambert.dart';
import 'package:flutter_test/flutter_test.dart';

Requisition _exemple() {
  final z = ZoneLambert.parCode('EPSG:26191');
  // Carré de 50 m autour de X=300000, Y=380000 (région de Casablanca)
  final coins = [
    [300000.0, 380000.0],
    [300050.0, 380000.0],
    [300050.0, 380050.0],
    [300000.0, 380050.0],
  ];
  return Requisition(id: 'abcdef123456', numero: '12345/C', proprietaire: 'Société Démo')
    ..bornes.addAll([
      for (var i = 0; i < coins.length; i++)
        () {
          final g = Lambert.versWgs84(coins[i][0], coins[i][1], z);
          return Borne(numero: 'B${i + 1}', lat: g.lat, lon: g.lon);
        }(),
    ]);
}

void main() {
  test('aller-retour WGS84 <-> Lambert au centimètre', () {
    final z = ZoneLambert.parCode('EPSG:26191');
    final g = Lambert.versWgs84(300000, 380000, z);
    expect(g.lat, closeTo(34.0, 1.0)); // nord-ouest du Maroc
    final l = Lambert.versLambert(g.lat, g.lon, z);
    expect(l.x, closeTo(300000, 0.01));
    expect(l.y, closeTo(380000, 0.01));
  });

  test('export .dat', () {
    final t = DatWriter.texte(_exemple()).split('\r\n');
    expect(t.first, 'B1 300000.00 380000.00');
    expect(t[2], 'B3 300050.00 380050.00');
  });

  test('export Shapefile : en-têtes et tailles', () {
    final f = Exporter.fichiersShapefile(_exemple());
    expect(f.keys, containsAll(['REQ_12345_C.shp', 'REQ_12345_C.dbf', 'REQ_12345_C_bornes.shp']));

    final shp = ByteData.sublistView(f['REQ_12345_C.shp']!);
    expect(shp.getInt32(0, Endian.big), 9994);
    expect(shp.getInt32(24, Endian.big) * 2, f['REQ_12345_C.shp']!.length);
    expect(shp.getInt32(32, Endian.little), 5); // polygone
    expect(shp.getInt32(100 + 8 + 40, Endian.little), 5); // 4 bornes + fermeture

    final shx = f['REQ_12345_C.shx']!;
    expect(shx.length, 108);

    final dbf = ByteData.sublistView(f['REQ_12345_C.dbf']!);
    expect(dbf.getUint32(4, Endian.little), 1);
    expect(utf8.decode(f['REQ_12345_C.prj']!), contains('Lambert_Conformal_Conic'));

    final pts = ByteData.sublistView(f['REQ_12345_C_bornes.shp']!);
    expect(pts.getInt32(32, Endian.little), 1); // point
    expect(f['REQ_12345_C_bornes.shp']!.length, 100 + 4 * 28);
  });
}
