import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/format.dart';

void main() {
  test('pace', () {
    expect(formatPace(1000 / 330), '5:30 /km');
    expect(formatPace(1000 / 305), '5:05 /km');
    expect(formatPace(0.2), '–:–– /km');
    expect(formatPace(0), '–:–– /km');
  });
  test('speed', () => expect(formatSpeed(24.3 / 3.6), '24.3 km/h'));
  test('distance', () {
    expect(formatDistance(5020), '5.02 km');
    expect(formatDistance(1000), '1.00 km');
    expect(formatDistance(849.6), '850 m');
  });
  test('duration', () {
    expect(formatDuration(3723), '1:02:03');
    expect(formatDuration(725), '12:05');
    expect(formatDuration(5), '0:05');
  });
}
