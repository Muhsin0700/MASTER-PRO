import 'package:flutter_test/flutter_test.dart';
import 'package:master_sat/main.dart';

void main() {
  group('Satellite pointing calculations', () {
    test('satellite due east from equator has 90 degree azimuth', () {
      final result = calculatePointing(0, 0, 42);
      expect(result.azimuth, closeTo(90, 0.01));
      expect(result.elevation.isFinite, isTrue);
    });

    test('LNB skew is zero on the equator', () {
      expect(calculateLnbSkew(0, 0, 52.5), 0);
    });

    test('pointing angles stay in valid ranges', () {
      final result = calculatePointing(40.0, 69.6, 80.0);
      expect(result.azimuth, inInclusiveRange(0, 360));
      expect(result.elevation, inInclusiveRange(-90, 90));
    });
  });
}
