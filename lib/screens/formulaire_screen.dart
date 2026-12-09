import 'package:flutter/material.dart';

import '../models/requisition.dart';
import '../services/lambert.dart';
import '../services/storage.dart';

/// Saisie des informations complémentaires de la réquisition.
class FormulaireScreen extends StatefulWidget {
  const FormulaireScreen({super.key, required this.requisition});
  final Requisition requisition;

  @override
  State<FormulaireScreen> createState() => _FormulaireScreenState();
}

class _FormulaireScreenState extends State<FormulaireScreen> {
  final _form = GlobalKey<FormState>();
  late final _numero = TextEditingController(text: widget.requisition.numero);
  late final _proprio = TextEditingController(text: widget.requisition.proprietaire);
  late final _commune = TextEditingController(text: widget.requisition.commune);
  late final _lieuDit = TextEditingController(text: widget.requisition.lieuDit);
  late final _sup = TextEditingController(
      text: widget.requisition.superficieDeclaree?.toStringAsFixed(0) ?? '');
  late final _obs = TextEditingController(text: widget.requisition.observations);
  late String _zone = widget.requisition.zoneLambert;

  Future<void> _valider() async {
    if (!_form.currentState!.validate()) return;
    final r = widget.requisition
      ..numero = _numero.text.trim()
      ..proprietaire = _proprio.text.trim()
      ..commune = _commune.text.trim()
      ..lieuDit = _lieuDit.text.trim()
      ..superficieDeclaree = double.tryParse(_sup.text.replaceAll(',', '.'))
      ..observations = _obs.text.trim()
      ..zoneLambert = _zone;
    await Storage.enregistrer(r);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Informations de la réquisition')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('champ_numero'),
              controller: _numero,
              decoration: const InputDecoration(labelText: 'N° de réquisition *'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
            ),
            TextFormField(controller: _proprio, decoration: const InputDecoration(labelText: 'Propriétaire / requérant')),
            TextFormField(controller: _commune, decoration: const InputDecoration(labelText: 'Commune')),
            TextFormField(controller: _lieuDit, decoration: const InputDecoration(labelText: 'Lieu-dit / douar')),
            TextFormField(
              controller: _sup,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Superficie déclarée (m²)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _zone,
              decoration: const InputDecoration(labelText: 'Zone Lambert'),
              items: [
                for (final z in ZoneLambert.zones)
                  DropdownMenuItem(value: z.epsg, child: Text('${z.nom} (${z.epsg})')),
              ],
              onChanged: (v) => setState(() => _zone = v ?? _zone),
            ),
            TextFormField(
              controller: _obs,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Observations'),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('btn_enregistrer'),
              onPressed: _valider,
              icon: const Icon(Icons.check),
              label: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
