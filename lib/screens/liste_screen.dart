import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/requisition.dart';
import '../services/geometry.dart';
import '../services/storage.dart';
import 'carte_screen.dart';
import 'formulaire_screen.dart';

class ListeScreen extends StatefulWidget {
  const ListeScreen({super.key});

  @override
  State<ListeScreen> createState() => _ListeScreenState();
}

class _ListeScreenState extends State<ListeScreen> {
  List<Requisition> _items = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final items = await Storage.toutes();
    if (!mounted) return;
    setState(() {
      _items = items;
      _chargement = false;
    });
  }

  Future<void> _nouvelle() async {
    final r = Requisition(id: const Uuid().v4(), numero: '');
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormulaireScreen(requisition: r)),
    );
    if (ok == true && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CarteScreen(requisition: r)),
      );
    }
    _charger();
  }

  Future<void> _ouvrir(Requisition r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CarteScreen(requisition: r)),
    );
    _charger();
  }

  Future<void> _supprimer(Requisition r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer la réquisition ?'),
        content: Text('Réquisition ${r.numero} et ses ${r.bornes.length} bornes.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) {
      await Storage.supprimer(r);
      _charger();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Réquisitions')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('btn_nouvelle'),
        onPressed: _nouvelle,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle réquisition'),
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('Aucune réquisition. Appuyez sur + pour commencer.'))
              : ListView.separated(
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final r = _items[i];
                    final sup = Geometrie.superficie(Geometrie.sommets(r));
                    return ListTile(
                      leading: const Icon(Icons.crop_square),
                      title: Text('Réq. ${r.numero.isEmpty ? '(sans n°)' : r.numero}'),
                      subtitle: Text(
                          '${r.proprietaire}  ·  ${r.bornes.length} bornes  ·  ${Geometrie.formatHaACa(sup)}'),
                      onTap: () => _ouvrir(r),
                      onLongPress: () => _supprimer(r),
                    );
                  },
                ),
    );
  }
}
