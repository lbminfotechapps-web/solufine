import '../models/visiting_card_model.dart';

class VisitingCardParser {

  static final _emailRegex = RegExp(
    r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}',
    caseSensitive: false,
  );

  static final _mobileRegex = RegExp(
    r'(?<!\d)(?:(?:\+91|91|0)[\s-]?)?'
    r'[6-9](?:[\s-]?\d){9}(?!\d)',
  );

  static final _gstRegex = RegExp(
    r'(?<![A-Z0-9])'
    r'[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]'
    r'[1-9A-Z]Z[0-9A-Z]'
    r'(?![A-Z0-9])',
    caseSensitive: false,
  );

  static final _websiteRegex = RegExp(
    r'(?:https?://|www\.)'
    r'[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
    r'(?:/[^\s]*)?',
    caseSensitive: false,
  );

  static final _shopRegex = RegExp(
    r'krushi|krishi|agro|agri|agriculture|'
    r'fertili[sz]er|pesticide|seeds|'
    r'traders|enterprise|agency|agencies|'
    r'seva kendra|service center|'
    r'nursery|distributor|corporation|'
    r'कृषी|कृषि|सेवा केंद्र|'
    r'अॅग्रो|ॲग्रो|एग्रो|'
    r'ट्रेडर्स|एजन्सी|फर्टिलायझर|'
    r'खते|बियाणे|औषधे',
    caseSensitive: false,
  );

  static final _ownerRegex = RegExp(
    r'^(owner|proprietor|contact person|'
    r'name|prop\.?|मालक|प्रोप्रायटर|नाव)'
    r'\s*[:.\-]?\s+',
    caseSensitive: false,
  );

  static final _designationRegex = RegExp(
    r'proprietor|owner|manager|director|'
    r'founder|partner|sales executive|'
    r'व्यवस्थापक|मालक|संचालक',
    caseSensitive: false,
  );

  static final _addressRegex = RegExp(
    r'address|road|street|lane|'
    r'near|opposite|behind|'
    r'shop no|plot no|building|'
    r'market|chowk|nagar|'
    r'taluka|tal\.|dist\.|district|'
    r'maharashtra|india|'
    r'nashik|pune|mumbai|jalgaon|'
    r'ahmednagar|ahilyanagar|'
    r'पत्ता|रोड|नगर|चौक|'
    r'ता\.|जि\.|तालुका|जिल्हा|'
    r'महाराष्ट्र|नाशिक|पुणे|जळगाव',
    caseSensitive: false,
  );

  static final _pinRegex = RegExp(
    r'\b[1-9]\d{5}\b',
  );

  VisitingCardModel parse(String rawText) {
    final text = _normalizeDigits(rawText);

    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    // =============================================
    // GST NUMBER
    // =============================================

    final gstNo = _gstRegex
            .firstMatch(text)
            ?.group(0)
            ?.toUpperCase() ??
        '';

    // Remove GST and email before searching for phones.

    final contactText = text
        .replaceAll(_gstRegex, ' ')
        .replaceAll(_emailRegex, ' ')
        .replaceAll(_websiteRegex, ' ');

    // =============================================
    // MOBILE NUMBERS
    // =============================================

    final mobiles = _mobileRegex
        .allMatches(contactText)
        .map((match) {
          final digits = match.group(0)!
              .replaceAll(RegExp(r'\D'), '');

          return digits.replaceFirst(
            RegExp(r'^(?:91|0)(?=\d{10}$)'),
            '',
          );
        })
        .where((number) {
          return RegExp(r'^[6-9]\d{9}$')
              .hasMatch(number);
        })
        .toSet()
        .toList();

    // =============================================
    // EMAIL AND WEBSITE
    // =============================================

    final email = _emailRegex
            .firstMatch(text)
            ?.group(0) ??
        '';

    final website = _websiteRegex
            .firstMatch(
              text.replaceAll(_emailRegex, ' '),
            )
            ?.group(0) ??
        '';

    String shopName = '';
    String ownerName = '';
    String designation = '';

    final addressLines = <String>[];
    final possibleNames = <String>[];

    // =============================================
    // ANALYZE INDIVIDUAL TEXT LINES
    // =============================================

    for (final line in lines) {

      final cleaned = line
          .replaceAll(_gstRegex, '')
          .replaceAll(_emailRegex, '')
          .replaceAll(_websiteRegex, '')
          .replaceAll(_mobileRegex, '')
          .trim();

      if (cleaned.isEmpty) continue;

      // Explicit owner name.
      if (_ownerRegex.hasMatch(cleaned)) {
        final name = cleaned
            .replaceFirst(_ownerRegex, '')
            .trim();

        if (_isPossibleName(name)) {
          ownerName = name;
          continue;
        }
      }

      // Shop name.
      if (shopName.isEmpty &&
          _shopRegex.hasMatch(cleaned) &&
          !_addressRegex.hasMatch(cleaned)) {
        shopName = cleaned;
        continue;
      }

      // Address.
      if (_addressRegex.hasMatch(cleaned) ||
          _pinRegex.hasMatch(cleaned)) {
        addressLines.add(cleaned);
        continue;
      }

      // Designation.
      if (_designationRegex.hasMatch(cleaned)) {
        if (designation.isEmpty) {
          designation = cleaned;
        }
        continue;
      }

      if (_isPossibleName(cleaned)) {
        possibleNames.add(cleaned);
      }
    }

    // =============================================
    // FIND OWNER NEAR DESIGNATION
    // =============================================

    if (ownerName.isEmpty &&
        designation.isNotEmpty) {
      final index = lines.indexOf(designation);

      if (index > 0 &&
          possibleNames.contains(lines[index - 1])) {
        ownerName = lines[index - 1];
      }
    }

    // =============================================
    // FIND OWNER FROM REMAINING LINES
    // =============================================

    if (ownerName.isEmpty && shopName.isNotEmpty) {
      for (final name in possibleNames) {
        if (name != shopName) {
          ownerName = name;
          break;
        }
      }
    }

    return VisitingCardModel(
      shopName: shopName,
      ownerName: ownerName,
      mobileNo: mobiles.isNotEmpty
          ? mobiles.first
          : '',
      alternateMobileNo: mobiles.length > 1
          ? mobiles[1]
          : '',
      gstNo: gstNo,
      email: email,
      website: website,
      designation: designation,
      address: addressLines.toSet().join(', '),
      rawText: rawText,
    );
  }

  bool _isPossibleName(String value) {
    if (value.length < 3 || value.length > 60) {
      return false;
    }

    if (RegExp(r'[0-9@:/]').hasMatch(value)) {
      return false;
    }

    if (_shopRegex.hasMatch(value) ||
        _addressRegex.hasMatch(value) ||
        _designationRegex.hasMatch(value)) {
      return false;
    }

    final words = value
        .trim()
        .split(RegExp(r'\s+'));

    return words.length >= 2 &&
        words.length <= 5;
  }

  String _normalizeDigits(String value) {
    const digits = '०१२३४५६७८९';

    for (int i = 0; i < digits.length; i++) {
      value = value.replaceAll(
        digits[i],
        i.toString(),
      );
    }

    return value;
  }
}