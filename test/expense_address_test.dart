import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';

import '../lib/features/running_expense/services/expense_location_service.dart';

void main() {
  test('uses the formatted street once', () {
    const street = '892/71, Kanifnath Nagar, Wadala Parisar, Pathardi, '
        'Nashik, Maharashtra 422009, India';
    final place = Placemark(
      name: '892/71',
      street: street,
      subLocality: 'Pathardi',
      locality: 'Nashik',
      subAdministrativeArea: 'Nashik Division',
      administrativeArea: 'Maharashtra',
      postalCode: '422009',
      country: 'India',
    );
    expect(ExpenseLocationService.formatAddress(place), street);
  });

  test('adds missing fields to a partial street', () {
    final place = Placemark(
      name: '892/71',
      street: '892/71, Pathardi',
      subLocality: 'pathardi',
      locality: 'Nashik',
      country: 'India',
    );
    expect(
      ExpenseLocationService.formatAddress(place),
      '892/71, Pathardi, Nashik, India',
    );
  });
}
