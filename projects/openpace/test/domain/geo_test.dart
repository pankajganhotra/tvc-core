import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/geo.dart';

void main() {
  test('one degree of longitude at equator', () {
    expect(haversineMeters(0, 0, 0, 1), closeTo(111195.08, 0.5));
  });
  test('zero distance', () {
    expect(haversineMeters(12.9, 77.6, 12.9, 77.6), 0);
  });
}
