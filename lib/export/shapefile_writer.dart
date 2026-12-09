import 'dart:convert';
import 'dart:typed_data';

/// Champ attributaire d'un fichier .dbf.
class ChampDbf {
  const ChampDbf(this.nom, this.type, this.longueur, [this.decimales = 0]);
  final String nom; // 10 caractères max
  final String type; // 'C' texte, 'N' numérique
  final int longueur;
  final int decimales;
}

/// Une entité : géométrie (liste d'anneaux de points [x, y]) + attributs.
class Entite {
  Entite(this.anneaux, this.attributs);
  final List<List<List<double>>> anneaux; // point : un seul anneau d'un point
  final List<Object?> attributs;
}

/// Écriture minimale d'un Shapefile ESRI (.shp, .shx, .dbf, .prj, .cpg).
/// typeShape : 1 = Point, 5 = Polygon.
class ShapefileWriter {
  static const point = 1;
  static const polygone = 5;

  /// Retourne les fichiers sous forme {extension: octets}.
  static Map<String, Uint8List> ecrire({
    required int typeShape,
    required List<ChampDbf> champs,
    required List<Entite> entites,
    required String prjWkt,
  }) async {
    final contenus = entites.map((e) => _contenu(typeShape, e)).toList();

    // Emprise globale
    var xmin = double.infinity, ymin = double.infinity;
    var xmax = -double.infinity, ymax = -double.infinity;
    for (final e in entites) {
      for (final a in e.anneaux) {
        for (final p in a) {
          if (p[0] < xmin) xmin = p[0];
          if (p[0] > xmax) xmax = p[0];
          if (p[1] < ymin) ymin = p[1];
          if (p[1] > ymax) ymax = p[1];
        }
      }
    }
    if (entites.isEmpty) xmin = ymin = xmax = ymax = 0;

    final shpLongueur = 100 + contenus.fold<int>(0, (s, c) => s + 8 + c.length);
    final shp = BytesBuilder()
      ..add(_entete(shpLongueur, typeShape, xmin, ymin, xmax, ymax));
    final shx = BytesBuilder()
      ..add(_entete(100 + 8 * contenus.length, typeShape, xmin, ymin, xmax, ymax));

    var offset = 100;
    for (var i = 0; i < contenus.length; i++) {
      final c = contenus[i];
      final rh = ByteData(8)
        ..setInt32(0, i + 1, Endian.big)
        ..setInt32(4, c.length ~/ 2, Endian.big);
      shp
        ..add(rh.buffer.asUint8List())
        ..add(c);
      final ix = ByteData(8)
        ..setInt32(0, offset ~/ 2, Endian.big)
        ..setInt32(4, c.length ~/ 2, Endian.big);
      shx.add(ix.buffer.asUint8List());
      offset += 8 + c.length;
    }

    return {
      'shp': shp.toBytes(),
      'shx': shx.toBytes(),
      'dbf': _dbf(champs, entites),
      'prj': Uint8List.fromList(utf8.encode(prjWkt)),
      'cpg': Uint8List.fromList(utf8.encode('UTF-8')),
    };
  }

  static Uint8List _entete(int longueurOctets, int type, double xmin,
      double ymin, double xmax, double ymax) {
    final b = ByteData(100)
      ..setInt32(0, 9994, Endian.big)
      ..setInt32(24, longueurOctets ~/ 2, Endian.big)
      ..setInt32(28, 1000, Endian.little)
      ..setInt32(32, type, Endian.little)
      ..setFloat64(36, xmin, Endian.little)
      ..setFloat64(44, ymin, Endian.little)
      ..setFloat64(52, xmax, Endian.little)
      ..setFloat64(60, ymax, Endian.little);
    return b.buffer.asUint8List();
  }

  static Uint8List _contenu(int type, Entite e) {
    if (type == point) {
      final p = e.anneaux.first.first;
      final b = ByteData(20)
        ..setInt32(0, point, Endian.little)
        ..setFloat64(4, p[0], Endian.little)
        ..setFloat64(12, p[1], Endian.little);
      return b.buffer.asUint8List();
    }
    // Polygone : anneaux fermés, extérieur en sens horaire.
    final anneaux = e.anneaux.map((a) {
      final r = List<List<double>>.from(a);
      if (r.first[0] != r.last[0] || r.first[1] != r.last[1]) r.add(r.first);
      if (_aireSignee(r) > 0) return r.reversed.toList(); // anti-horaire -> horaire
      return r;
    }).toList();
    final nbPoints = anneaux.fold<int>(0, (s, a) => s + a.length);
    final taille = 44 + 4 * anneaux.length + 16 * nbPoints;
    final b = ByteData(taille);
    var xmin = double.infinity, ymin = double.infinity;
    var xmax = -double.infinity, ymax = -double.infinity;
    for (final a in anneaux) {
      for (final p in a) {
        if (p[0] < xmin) xmin = p[0];
        if (p[0] > xmax) xmax = p[0];
        if (p[1] < ymin) ymin = p[1];
        if (p[1] > ymax) ymax = p[1];
      }
    }
    b
      ..setInt32(0, polygone, Endian.little)
      ..setFloat64(4, xmin, Endian.little)
      ..setFloat64(12, ymin, Endian.little)
      ..setFloat64(20, xmax, Endian.little)
      ..setFloat64(28, ymax, Endian.little)
      ..setInt32(36, anneaux.length, Endian.little)
      ..setInt32(40, nbPoints, Endian.little);
    var o = 44;
    var debut = 0;
    for (final a in anneaux) {
      b.setInt32(o, debut, Endian.little);
      o += 4;
      debut += a.length;
    }
    for (final a in anneaux) {
      for (final p in a) {
        b.setFloat64(o, p[0], Endian.little);
        b.setFloat64(o + 8, p[1], Endian.little);
        o += 16;
      }
    }
    return b.buffer.asUint8List();
  }

  static double _aireSignee(List<List<double>> r) {
    var a = 0.0;
    for (var i = 0; i < r.length - 1; i++) {
      a += r[i][0] * r[i + 1][1] - r[i + 1][0] * r[i][1];
    }
    return a / 2;
  }

  static Uint8List _dbf(List<ChampDbf> champs, List<Entite> entites) {
    final longueurEnr = 1 + champs.fold<int>(0, (s, c) => s + c.longueur);
    final longueurEntete = 32 + 32 * champs.length + 1;
    final now = DateTime.now();
    final h = ByteData(32)
      ..setUint8(0, 0x03)
      ..setUint8(1, now.year - 1900)
      ..setUint8(2, now.month)
      ..setUint8(3, now.day)
      ..setUint32(4, entites.length, Endian.little)
      ..setUint16(8, longueurEntete, Endian.little)
      ..setUint16(10, longueurEnr, Endian.little)
      ..setUint8(29, 0x00);
    final out = BytesBuilder()..add(h.buffer.asUint8List());
    for (final c in champs) {
      final d = Uint8List(32);
      final nom = ascii.encode(c.nom.length > 10 ? c.nom.substring(0, 10) : c.nom);
      d.setRange(0, nom.length, nom);
      d[11] = c.type.codeUnitAt(0);
      d[16] = c.longueur;
      d[17] = c.decimales;
      out.add(d);
    }
    out.addByte(0x0D);
    for (final e in entites) {
      out.addByte(0x20);
      for (var i = 0; i < champs.length; i++) {
        out.add(_valeur(champs[i], i < e.attributs.length ? e.attributs[i] : null));
      }
    }
    out.addByte(0x1A);
    return out.toBytes();
  }

  static List<int> _valeur(ChampDbf c, Object? v) {
    if (c.type == 'N') {
      final s = v == null
          ? ''
          : (v is num ? v.toStringAsFixed(c.decimales) : v.toString());
      final t = s.length > c.longueur ? s.substring(0, c.longueur) : s;
      return ascii.encode(t.padLeft(c.longueur));
    }
    // Texte UTF-8 tronqué sans couper un caractère multi-octets
    var bytes = utf8.encode(v?.toString() ?? '');
    while (bytes.length > c.longueur) {
      final s = utf8.decode(bytes, allowMalformed: true);
      bytes = utf8.encode(s.substring(0, s.length - 1));
    }
    return [...bytes, ...List.filled(c.longueur - bytes.length, 0x20)];
  }
}
