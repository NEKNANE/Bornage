import 'package:bornage_app/services/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('superficie d\'un carré de 100 m', () {
    final s = [
      SommetLambert('B1', 0, 0),
      SommetLambert('B2', 100, 0),
      SommetLambert('B3', 100, 100),
      SommetLambert('B4', 0, 100),
    ];
    expect(Geometrie.superficie(s), 10000);
    expect(Geometrie.longueursCotes(s), [100, 100, 100, 100]);
    expect(Geometrie.formatHaACa(12345), '1 ha 23 a 45 ca');
  });
}
