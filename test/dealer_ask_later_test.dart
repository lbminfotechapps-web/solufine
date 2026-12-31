import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:solufine/core/services/nearby_dealer/dealer_ask_later_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<bool> skipped(double latitude, {String user = '42'}) =>
      DealerAskLaterService.isLocationSkipped(
        userId: user,
        latitude: latitude,
        longitude: 77,
      );

  Future<void> save(double latitude) => DealerAskLaterService.saveLocation(
    userId: '42',
    latitude: latitude,
    longitude: 77,
  );

  test('Repeated checks skip only saved areas for this account', () async {
    SharedPreferences.setMockInitialValues({});
    await save(28);
    expect(await skipped(28), isTrue);
    expect(await skipped(28.0008), isTrue);
    expect(await skipped(28.001), isFalse);
    expect(await skipped(28, user: '43'), isFalse);
    await save(28.002);
    expect(await skipped(28.002), isTrue);
    expect(await skipped(28), isTrue);
  });

  test('Previous day: saved area is eligible again today', () async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    SharedPreferences.setMockInitialValues({
      'nearby_dealer_ask_later_42': jsonEncode([
        {
          'date': yesterday.toIso8601String().split('T').first,
          'latitude': 28,
          'longitude': 77,
        },
      ]),
    });
    expect(await skipped(28), isFalse);
    await save(28);
    expect(await skipped(28), isTrue);
  });
}
