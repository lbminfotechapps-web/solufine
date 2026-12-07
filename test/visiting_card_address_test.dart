import 'package:flutter_test/flutter_test.dart';
import 'package:solufine/features/visiting_card/data/utils/visiting_card_parser.dart';

void main() {
  final parser = VisitingCardParser();

  test('strips OCR decoration and formats the address on one line', () {
    const expected = 'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र - 422001.';

    for (final label in ['o   ***पता***       ', '○ ***पत्ता***:\n', '***पता***\n']) {
      final card = parser.parse(
        '$label'
        'दुकान क्र. 12, मार्केट रोड,\n'
        'नाशिक,महाराष्ट्र - 422001.',
      );

      expect(card.address, expected);
    }
  });

  test('preserves the full address on the Marathi sample card', () {
    final card = parser.parse(
      'श्री कृषी सेवा केंद्र\n'
      'राजेश पाटील\n'
      'मालक / प्रोप्रायटर\n'
      'पत्ता : दुकान क्र. 12, मार्केट रोड,\n'
      'नाशिक, महाराष्ट्र - 422001',
    );

    expect(
      card.address,
      'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र - 422001',
    );
  });

  test('keeps a Hindi address continuation without a keyword', () {
    final card = parser.parse(
      'पता:\n'
      'दुकान नं. १२\n'
      'शिवाजी कॉलोनी\n'
      '४२२००१\n'
      'ईमेल: info@example.com',
    );

    expect(card.address, 'दुकान नं. 12, शिवाजी कॉलोनी, 422001');
    expect(card.email, 'info@example.com');
  });

  test('keeps shop and header text out of a labeled address', () {
    final card = parser.parse(
      'नाशिक, महाराष्ट्र\n'
      'श्री कृषी सेवा केंद्र नाशिक\n'
      'राजेश पाटील\n'
      'मालक\n'
      'पत्ता : दुकान क्र. 12, मार्केट रोड,\n'
      'नाशिक, महाराष्ट्र - 422001',
    );

    expect(card.shopName, 'श्री कृषी सेवा केंद्र नाशिक');
    expect(card.ownerName, 'राजेश पाटील');
    expect(card.address, 'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र - 422001');
  });

  test('removes Latin OCR duplicates with the same Marathi address PIN', () {
    const expected = 'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र - 422001';

    for (final separator in ['\n', ',1 ']) {
      final card = parser.parse(
        'Ffer,HRRIg-422001${separator}दुकानक्र. 12, मार्केट रोड,\n'
        'नाशिक, महाराष्ट्र - 422001',
      );

      expect(card.address, expected);
    }
  });

  test('strips a numbered Marathi address label and keeps the shop number', () {
    final card = parser.parse(
      '1 पत्ता : दुकानक्र. 12, मार्केट रोड,\n'
      'नाशिक, महाराष्ट्र - 422001',
    );

    expect(card.address, 'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र - 422001');
  });

  test('maps labeled Hindi business and contact details', () {
    final card = parser.parse(
      'दुकान का नाम: हरित किसान भंडार\n'
      'मालिक का नाम:अमित शर्मा\n'
      'मोबाइल: +९१ ९८७६५ ४३२१०\n'
      'वैकल्पिक मोबाइल: ९१२३४ ५६७८९\n'
      'ई-मेल: info@example.com\n'
      'जीएसटी: 27ABCDE1234F1Z5\n'
      'पता: दुकान क्र. 12, मार्केट रोड,\n'
      'नाशिक, महाराष्ट्र - 422001',
    );

    expect(card.shopName, 'हरित किसान भंडार');
    expect(card.ownerName, 'अमित शर्मा');
    expect(card.mobileNo, '9876543210');
    expect(card.alternateMobileNo, '9123456789');
    expect(card.email, 'info@example.com');
    expect(card.gstNo, '27ABCDE1234F1Z5');
    expect(card.address, 'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र - 422001');
  });

  test('keeps fallback OCR contact details out of the primary address', () {
    final card = parser.parse(
      'पता: दुकान क्र. 12, मार्केट रोड,\nनाशिक, महाराष्ट्र',
      fallbackText: 'Address: Ffer,HRRIg-422001\ninfo@example.com',
    );

    expect(card.address, 'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र');
    expect(card.email, 'info@example.com');
  });

  test('keeps the first populated labeled address together', () {
    final card = parser.parse(
      'पत्ता: दुकान क्र. 12, मार्केट रोड,\n'
      'नाशिक, महाराष्ट्र - 422001\n'
      'Address: Nashik - 422001',
    );

    expect(card.address, 'दुकान क्र. 12, मार्केट रोड, नाशिक, महाराष्ट्र - 422001');
  });

  test('reads the Hindi sample when OCR separates the label and value columns', () {
    final card = parser.parse(
      'श्री कृषि सेवा केन्द्र\n'
      'राजेश पाटिल\n'
      'स्वामी / प्रोप्राइटर\n'
      'मोबाइल नं.\nवैकल्पिक नं.\nईमेल\nजीएसटी नं.\nपता\n'
      ':\n'
      ': 98765 43210\n'
      ': 91234 56789\n'
      ': rajesh.krushi@example.com\n'
      ': 27ABCDE1234F1Z5\n'
      ': दुकान क्र. 12, मार्केट रोड,\n'
      'नासिक, महाराष्ट्र – 422001',
    );

    expect(card.address, 'दुकान क्र. 12, मार्केट रोड, नासिक, महाराष्ट्र – 422001');
  });

  test('reads a standalone Hindi address label followed by a colon line', () {
    final card = parser.parse(
      'पता\n:\nदुकान क्र. 12, मार्केट रोड,\nनासिक, महाराष्ट्र – 422001',
    );

    expect(card.address, 'दुकान क्र. 12, मार्केट रोड, नासिक, महाराष्ट्र – 422001');
  });

  test('completes a partial Hindi address from the same OCR reading', () {
    const street = 'दुकान क्र. 12, मार्केट रोड,';
    const city = 'नासिक, महाराष्ट्र – 422001';
    const contact = 'ईमेल: info@example.com';

    for (final text in [
      'पता: $street\n$contact\n$city',
      '$street\n$contact\nपता: $city',
    ]) {
      expect(parser.parse(text).address, '$street $city');
    }
  });

  test('keeps a partial address when multiple street lines could belong to it', () {
    final card = parser.parse(
      'दुकान क्र. 12, मार्केट रोड\n'
      'दुकान क्र. 18, स्टेशन रोड\n'
      'पता: नासिक, महाराष्ट्र – 422001',
    );

    expect(card.address, 'नासिक, महाराष्ट्र – 422001');
  });
}
