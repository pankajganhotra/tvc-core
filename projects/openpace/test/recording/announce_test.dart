import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/recording/announce.dart';

void main() {
  test('nothing before the first km or inside the same km', () {
    expect(
      kmAnnouncement(meters: 999, lastKm: 0, seconds: 300, ride: false),
      isNull,
    );
    expect(
      kmAnnouncement(meters: 1500, lastKm: 1, seconds: 450, ride: false),
      isNull,
    );
  });

  test('says km, time and pace when a new km is passed', () {
    expect(
      kmAnnouncement(meters: 5003, lastKm: 4, seconds: 1690, ride: false),
      '5 kilometres. Time 28 minutes 10 seconds. Pace 5 minutes 38 per kilometre.',
    );
    expect(
      kmAnnouncement(meters: 1001, lastKm: 0, seconds: 330, ride: false),
      startsWith('1 kilometre. '),
    );
  });

  test('long runs speak hours, rides speak speed', () {
    expect(
      kmAnnouncement(meters: 10000, lastKm: 9, seconds: 3725, ride: false),
      contains('1 hours 2 minutes'),
    );
    expect(
      kmAnnouncement(meters: 20000, lastKm: 19, seconds: 3600, ride: true),
      '20 kilometres. Time 1 hours 0 minutes. Average 20.0 kilometres per hour.',
    );
  });

  test('a jump over several km speaks once for the latest', () {
    expect(
      kmAnnouncement(meters: 3100, lastKm: 0, seconds: 900, ride: false),
      startsWith('3 kilometres.'),
    );
  });

  test('miles wording', () {
    final t = kmAnnouncement(
      meters: 1700,
      lastKm: 0,
      seconds: 480,
      ride: false,
      miles: true,
    );
    expect(t, contains('1 mile.'));
    expect(t, contains('per mile'));
  });
}
