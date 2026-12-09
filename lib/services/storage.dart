import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/requisition.dart';

/// Stockage local hors ligne (Android, iOS et navigateur).
class Storage {
  static const _prefixe = 'req_';

  static Future<List<Requisition>> toutes() async {
    final prefs = await SharedPreferences.getInstance();
    final list = <Requisition>[];
    for (final k in prefs.getKeys().where((k) => k.startsWith(_prefixe))) {
      try {
        list.add(Requisition.fromJson(
            jsonDecode(prefs.getString(k)!) as Map<String, dynamic>));
      } catch (_) {/* entrée corrompue ignorée */}
    }
    list.sort((a, b) => b.dateCreation.compareTo(a.dateCreation));
    return list;
  }

  static Future<void> enregistrer(Requisition r) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefixe${r.id}', jsonEncode(r.toJson()));
  }

  static Future<void> supprimer(Requisition r) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefixe${r.id}');
  }
}
