import '../models/visiting_card_model.dart';

class VisitingCardParser {

  static final _emailRegex = RegExp(
    r'[A-Z0-9_%+-]+(?:[ \t]*\.[ \t]*[A-Z0-9_%+-]+)*\s*@\s*'
    r'[A-Z0-9-]+(?:[ \t]*\.[ \t]*[A-Z0-9-]+)*[ \t]*\.[ \t]*[A-Z]{2,}\b',
    caseSensitive: false,
  );

  static final _mobileRegex = RegExp(
    r'(?<!\d)(?:(?:\(\+?91\)|\+[ \t]*91|91|0)[ \t\-\u2013]*)?'
    r'[6-9](?:[ \t\-\u2013]*\d){9}(?!\d)',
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

  static final _companyNameLabel = RegExp(
    r'^(?:company(?:\s+name)?|business\s+name|shop\s+name|'
    r'(?:दुकान|व्यवसाय|कंपनी|फर्म)\s+(?:का\s+नाम|चे\s+नाव|नाव))'
    r'\s*[:：\-]\s*',
    caseSensitive: false,
  );

  static final _shopRegex = RegExp(
    r'krushi|krishi|agro|agri|agriculture|'
    r'fertili[sz]er|pesticide|seeds|'
    r'traders|enterprise|agency|agencies|'
    r'seva kendra|service center|'
    r'nursery|distributor|corporation|'
    r'\b(?:pvt\.?\s+ltd|private\s+limited|limited|ltd|llp|llc|inc)\b|'
    r'कृषी|कृषि|सेवा केंद्र|'
    r'अॅग्रो|ॲग्रो|एग्रो|'
    r'ट्रेडर्स|ट्रेडिंग|एजन्सी|एजेंसी|एंटरप्राइजेज|फर्टिलायझर|'
    r'खते|बियाणे|औषधे',
    caseSensitive: false,
  );

  static final _ownerRegex = RegExp(
    r'^(owner|proprietor|contact person|'
    r'name|prop\.?|मालक|मालिक(?:\s+का\s+नाम)?|स्वामी|प्रोप्रायटर|प्रोपराइटर|नाव|नाम)'
    r'(?:\s*[:：.\-]\s*|\s+)',
    caseSensitive: false,
  );

  static final _alternateMobileLabel = RegExp(
    r'^(?:पर्यायी|वैकल्पिक|alternate|alternative)(?:\s|[:：.\-]|$)',
    caseSensitive: false,
  );

  static final _contactLabel = RegExp(
    r'^(?:मोबाइल|मोबाईल|फोन|दूरभाष|संपर्क|पर्यायी|वैकल्पिक|ईमेल|ई-मेल|'
    r'जीएसटी|वेबसाइट|mobile|phone|tel|email|e-mail|gst|website|alternate)'
    r'(?:\s|[:：.\-]|$)',
    caseSensitive: false,
  );

  static final _designationRegex = RegExp(
    r'proprietor|owner|manager|director|'
    r'founder|partner|sales executive|'
    r'व्यवस्थापक|मालक|मालिक|स्वामी|संचालक|प्रबंधक|निदेशक|प्रोपराइटर',
    caseSensitive: false,
  );

  static final _addressLabel = RegExp(
    r'^[ \t*#•●◦○]*(?:(?:\d+[.)]?|o)[ \t]+[ \t*#•●◦○]*)?'
    r'(?:address|पत्ता|पता)'
    r'(?:[ \t*#]*[:：\-–—][ \t]*|[ \t*#]+|$)',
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
    r'पत्ता|दुकान\s*(?:क्र\.|नं\.|संख्या)|रोड|सड़क|गली|नगर|चौक|कॉलोनी|'
    r'ता\.|जि\.|तालुका|जिल्हा|'
    r'महाराष्ट्र|नाशिक|नासिक|पुणे|जळगाव',
    caseSensitive: false,
  );

  static final _devanagari = RegExp(r'[\u0900-\u0965\u0970-\u097F]');
  static final _devanagariStreet = RegExp(
    r'दुकान\s*(?:क्र\.|नं\.|संख्या)|रोड|सड़क|गली|मार्ग',
  );

  static final _pinRegex = RegExp(
    r'\b[1-9]\d{5}\b',
  );

  VisitingCardModel parse(String primaryText, {String fallbackText = ''}) {
    final primaryLines = _lines(_normalizeDigits(primaryText));
    final rawText = [primaryText, if (fallbackText.isNotEmpty) fallbackText]
        .join('\n');
    final text = _normalizeDigits(rawText);
    final lines = _lines(text);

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

    final mobiles = _mobileRegex.allMatches(contactText).map(_mobileNumber).toSet();
    final alternateMatches = lines
        .where(_alternateMobileLabel.hasMatch)
        .expand(_mobileRegex.allMatches)
        .map(_mobileNumber);
    final labeledAlternate = alternateMatches.firstOrNull;
    final primaryNumbers = mobiles.where((number) => number != labeledAlternate);
    final mobile = primaryNumbers.firstOrNull ?? '';
    final alternate = labeledAlternate ??
        primaryNumbers.skip(1).firstOrNull ??
        '';

    // =============================================
    // EMAIL AND WEBSITE
    // =============================================

    final email = _emailRegex
            .firstMatch(text)
            ?.group(0)
            ?.replaceAll(RegExp(r'\s+'), '') ??
        '';

    final website = _websiteRegex
            .firstMatch(
              text.replaceAll(_emailRegex, ' '),
            )
            ?.group(0) ??
        '';

    String companyName = '';
    String shopName = '';
    String ownerName = '';
    String designation = '';

    final labeledAddressLines = <String>[];
    final addressCandidates = <String>[];
    final possibleNames = <String>[];
    bool readingAddress = false;

    // =============================================
    // ANALYZE INDIVIDUAL TEXT LINES
    // =============================================

    for (var index = 0; index < lines.length; index++) {
      final line = lines[index].replaceFirst(RegExp(r'^[:：]+\s*'), '');
      if (line.isEmpty) continue;
      final isPrimary = index < primaryLines.length;
      if (!isPrimary) readingAddress = false;

      final addressLabel = _addressLabel.firstMatch(line);
      if (addressLabel != null) {
        readingAddress = false;
        if (!isPrimary || labeledAddressLines.isNotEmpty) continue;
        readingAddress = true;
        final address = line.substring(addressLabel.end).trim();
        if (address.isNotEmpty) {
          labeledAddressLines.add(address);
          readingAddress = !_pinRegex.hasMatch(address);
        }
        continue;
      }

      if (_contactLabel.hasMatch(line)) {
        readingAddress = false;
        continue;
      }

      final cleaned = line
          .replaceAll(_gstRegex, '')
          .replaceAll(_emailRegex, '')
          .replaceAll(_websiteRegex, '')
          .replaceAll(_mobileRegex, '')
          .trim();

      if (readingAddress &&
          cleaned == line &&
          !_companyNameLabel.hasMatch(line) &&
          !_ownerRegex.hasMatch(line) &&
          !_designationRegex.hasMatch(line) &&
          !_shopRegex.hasMatch(line)) {
        labeledAddressLines.add(line);
        readingAddress = !_pinRegex.hasMatch(line);
        continue;
      }
      readingAddress = false;

      if (cleaned.isEmpty) continue;

      final companyLabel = _companyNameLabel.firstMatch(cleaned);
      if (companyLabel != null) {
        if (companyName.isEmpty) {
          companyName = cleaned.substring(companyLabel.end).trim();
        }
        continue;
      }

      // Explicit owner name.
      if (_ownerRegex.hasMatch(cleaned)) {
        final name = cleaned
            .replaceFirst(_ownerRegex, '')
            .trim();

        if (name.isNotEmpty && !RegExp(r'[0-9@:/]').hasMatch(name)) {
          ownerName = name;
          continue;
        }
      }

      // Shop name.
      if (shopName.isEmpty &&
          _shopRegex.hasMatch(cleaned) &&
          !_pinRegex.hasMatch(cleaned)) {
        shopName = cleaned;
        continue;
      }

      // Address.
      if (_addressRegex.hasMatch(cleaned) ||
          _pinRegex.hasMatch(cleaned)) {
        if (isPrimary) addressCandidates.add(cleaned);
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

    if (companyName.isNotEmpty) {
      shopName = companyName;
    }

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
      mobileNo: mobile,
      alternateMobileNo: alternate,
      gstNo: gstNo,
      email: email,
      website: website,
      designation: designation,
      address: _formatAddress(
        _addressLines(labeledAddressLines, addressCandidates),
      ),
      rawText: rawText,
    );
  }

  List<String> _lines(String text) => text
      .split(RegExp(r'[\r\n]+'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  String _mobileNumber(RegExpMatch match) {
    final digits = match.group(0)!.replaceAll(RegExp(r'\D'), '');
    return digits.replaceFirst(RegExp(r'^(?:91|0)(?=\d{10}$)'), '');
  }

  List<String> _addressLines(List<String> labeled, List<String> candidates) {
    if (labeled.isEmpty) return candidates;
    if (labeled.length != 1 || !_devanagari.hasMatch(labeled.single)) {
      return labeled;
    }

    final address = labeled.single;
    final hasStreet = _devanagariStreet.hasMatch(address);
    final hasPin = _pinRegex.hasMatch(address);
    if (hasStreet == hasPin) return labeled;

    final missingLines = candidates.where((candidate) {
      if (!_devanagari.hasMatch(candidate)) return false;
      return hasStreet
          ? _pinRegex.hasMatch(candidate) && !_devanagariStreet.hasMatch(candidate)
          : _devanagariStreet.hasMatch(candidate) && !_pinRegex.hasMatch(candidate);
    }).toSet();
    if (missingLines.length != 1) return labeled;

    return hasStreet
        ? [address, missingLines.single]
        : [missingLines.single, address];
  }

  String _formatAddress(List<String> lines) {
    final devanagariPins = lines
        .map((line) => _devanagari.firstMatch(line))
        .whereType<RegExpMatch>()
        .expand((match) => _pinRegex.allMatches(match.input, match.end))
        .map((match) => match.group(0)!)
        .toSet();
    final formattedLines = <String>{};

    for (final line in lines) {
      final firstDevanagari = _devanagari.firstMatch(line);
      final prefix = line.substring(0, firstDevanagari?.start ?? line.length);
      final duplicatePin = _pinRegex.allMatches(prefix).any(
        (match) => devanagariPins.contains(match.group(0)),
      );

      if (duplicatePin && firstDevanagari == null) continue;

      final addressLine = duplicatePin
          ? line.substring(firstDevanagari!.start)
          : line;
      final cleanLine = addressLine
          .replaceFirst(_addressLabel, '')
          .replaceAll('दुकानक्र.', 'दुकान क्र.')
          .replaceFirst(RegExp(r',+$'), '')
          .trim();
      if (cleanLine.isNotEmpty) formattedLines.add(cleanLine);
    }

    return formattedLines.join(', ').replaceAll(RegExp(r' *, *'), ', ');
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