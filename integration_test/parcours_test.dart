// Test de bout en bout, lancé sur simulateur iOS / émulateur Android :
//   flutter test integration_test
import 'package:bornage_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('créer une réquisition et poser 4 bornes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BornageApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_nouvelle')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('champ_numero')), '999/TEST');
    await tester.tap(find.byKey(const Key('btn_enregistrer')));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Désactiver l'ajout par toucher puis poser 4 bornes en déplaçant la carte
    await tester.tap(find.byTooltip('Ajout par toucher'));
    await tester.pump();
    final carte = find.byKey(const Key('carte'));
    for (final d in const [Offset(0, 0), Offset(-120, 0), Offset(0, -120), Offset(120, 0)]) {
      if (d != Offset.zero) await tester.drag(carte, d);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_reticule')));
      await tester.pumpAndSettle();
    }

    final resume = tester.widget<Text>(find.byKey(const Key('resume'))).data!;
    expect(resume, startsWith('4 bornes'));
    expect(resume, isNot(contains('0 ha 0 a 0 ca')));
  });
}
