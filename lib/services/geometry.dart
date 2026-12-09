import 'dart:math' as math;

import '../models/requisition.dart';
import 'lambert.dart';

class SommetLambert {
  SommetLambert(this.numero, this.x, this.y);
  final String numero;
  final double x;
  final double y;
}

/// Calculs planimétriques dans le plan Lambert (comme le cadastre).
class Geometrie {
  static List<SommetLambert> sommets(Requisition r) {
    final z = ZoneLambert.parCode(r.zoneLambert);
    return r.bornes.map((b) {
      final p = Lambert.versLambert(b.lat, b.lon, z);
      return SommetLambert(b.numero, p.x, p.y);
    }).toList();
  }

  /// Superficie en m² (formule de Gauss / shoelace).
  static double superficie(List<SommetLambert> s) {
    if (s.length < 3) return 0;
    var a = 0.0;
    for (var i = 0; i < s.length; i++) {
      final p = s[i];
      final q = s[(i + 1) % s.length];
      a += p.x * q.y - q.x * p.y;
    }
    return a.abs() / 2;
  }

  /// Aire signée : > 0 si sens anti-horaire.
  static double aireSignee(List<SommetLambert> s) {
    var a = 0.0;
    for (var i = 0; i < s.length; i++) {
      final p = s[i];
      final q = s[(i + 1) % s.length];
      a += p.x * q.y - q.x * p.y;
    }
    return a / 2;
  }

  static List<double> longueursCotes(List<SommetLambert> s) {
    if (s.length < 2) return [];
    return List.generate(s.length, (i) {
      final p = s[i];
      final q = s[(i + 1) % s.length];
      return math.sqrt(math.pow(q.x - p.x, 2) + math.pow(q.y - p.y, 2));
    });
  }

  /// Format cadastral : "1 ha 23 a 45 ca".
  static String formatHaACa(double m2) {
    final total = m2.round();
    final ha = total ~/ 10000;
    final a = (total % 10000) ~/ 100;
    final ca = total % 100;
    return '$ha ha $a a $ca ca';
  }
}
