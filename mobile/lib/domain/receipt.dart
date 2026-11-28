/// Conservative receipt suggestions, never inventory records or expiry guesses.
class ReceiptItem {
  const ReceiptItem(this.name, {this.quantity = '1 adet'});
  final String name, quantity;
}

const _letter = r'a-zA-ZçğıöşüÇĞİÖŞÜâîûÂÎÛ';
final _hasLetter = RegExp('[$_letter]');

/// Lines that are never products: totals, tax, payment, receipt metadata and
/// greetings. Matched at the start of the line.
final _metadata = RegExp(
  r'^(TOPLAM|ARA ?TOPLAM|GENEL ?TOPLAM|KDV|TOPKDV|TOP ?KDV|NAK[Iİ]T|KRED[Iİ]|BANKA|POS|ÖDEME|ODEME|PARA ÜSTÜ|PARA USTU|F[Iİ][ŞS]|TAR[Iİ]H|SAAT|VERG[Iİ]|V\.?D\.?|VKN|TCKN|MERS[Iİ]S|TEL|TELEFON|FAKS|ADRES|KAS[Iİ]YER|KASA|TE[ŞS]EKK\S*|HO[ŞS] ?GELD\S*|MÜ[ŞS]TER[Iİ]|MUSTER[Iİ]|[İI]ND[İI]R[İI]M|[İI]SKONTO|PUAN|ÜST[ÜU]|USTU|NO|Z ?NO|EK[ÜU] ?NO|BELGE|ONAY|PROVİZYON|PROVIZYON|REF|TERMINAL|TERM[İI]NAL|İŞYERİ|ISYERI|KART|ADET|TUTAR|MATRAH|SATIŞ|SATIS|İADE|IADE|İPTAL|IPTAL|ARA|BAKİYE|BAKIYE|NET|BRÜT|BRUT)(\s|:|\.|$)',
  caseSensitive: false,
  unicode: true,
);

/// Words anywhere in a line that mark store name, address, legal notes or
/// footer text. Product names do not contain these.
final _nonProduct = RegExp(
  r'(^|[\s.,:/(])('
  // Address
  r'MAH|MAHALLES[İI]|MH|SOK|SOKAK|SOKA[ĞG]I|SK|CAD|CADDES[İI]|CD|BULVAR|BULVARI|BLV|BLVD|APT|APARTMANI|PLAZA|S[İI]TES[İI]|NO\s*:|POSTA KODU'
  // Store / company
  r'|MARKET|MARKETİ|MARKETLER[İI]|MAĞAZA|MAGAZA|MAĞAZALARI|SUPERMARKET|SÜPERMARKET|HİPERMARKET|A\.?Ş|LTD|ŞT[İI]|STI|T[İI]C|SAN|ŞUBE|SUBE|GENEL MÜDÜRLÜK'
  // Legal / footer
  r'|MAL[İI] DE[ĞG]ER[İI]|BELGEN[İI]Z[İI]|SAKLAYINIZ|[İI]Y[İI] GÜNLER|TEKRAR BEKLER[İI]Z|TEST AMAÇLI|ÖRNEK F[İI][ŞS]|WWW|HTTP|E-?POSTA|E-?ARŞ[İI]V|E-?FATURA'
  r')(?=$|[\s.,:/)])',
  caseSensitive: false,
  unicode: true,
);

/// Something that looks like a date, time, phone number, email or web address.
final _dateLike = RegExp(r'\b\d{1,2}[./-]\d{1,2}[./-]\d{2,4}\b');
final _timeLike = RegExp(r'\b\d{1,2}:\d{2}(:\d{2})?\b');
final _contactLike = RegExp(r'@|\.com\b|\.tr\b', caseSensitive: false);

/// "ÇANKAYA / ANKARA" style district / city lines.
final _districtCity = RegExp(
  '^[$_letter]+( [$_letter]+)? ?/ ?[$_letter]+( [$_letter]+)?\$',
);

/// Separator lines such as "-----" or "=====".
final _separator = RegExp(r'^[-=_*.\s]{3,}$');

/// A price at the end of a line (e.g. "*32,50" or "59,90 TL").
final _price = RegExp(r'[*]?\d+[.,]\d{2}\s*(TL|₺)?$', caseSensitive: false);

/// Lines that mark the end of the receipt header (date, receipt number, line).
bool _isHeaderMarker(String line) =>
    _separator.hasMatch(line) ||
    _dateLike.hasMatch(line) ||
    RegExp(
      r'^(TAR[Iİ]H|SAAT|F[Iİ][ŞS] ?NO|F[Iİ][ŞS] ?SIRA)',
      caseSensitive: false,
      unicode: true,
    ).hasMatch(line);

/// Lines where the item list ends: everything after is totals and footer.
final _totalsStart = RegExp(
  r'^(TOPLAM|ARA ?TOPLAM|GENEL ?TOPLAM|TOPKDV|TOP ?KDV)(\s|:|\*|$)',
  caseSensitive: false,
  unicode: true,
);

bool _isNonProduct(String line) =>
    _metadata.hasMatch(line) ||
    _nonProduct.hasMatch(line) ||
    _dateLike.hasMatch(line) ||
    _timeLike.hasMatch(line) ||
    _contactLike.hasMatch(line) ||
    _districtCity.hasMatch(line) ||
    line.contains('***');

List<ReceiptItem> parseReceipt(String text) {
  final lines = [
    for (final raw in text.split(RegExp(r'[\r\n]+')))
      // OCR may write "İ" as "I" + a combining dot; fold it back.
      raw
          .replaceAll('I\u0307', 'İ')
          .replaceAll('\u0307', '')
          .trim()
          .replaceAll(RegExp(r'\s+'), ' '),
  ].where((l) => l.isNotEmpty).toList();

  // The store name and address sit above the date / receipt number / first
  // separator. If such a marker appears near the top, before any priced line,
  // drop everything above it.
  // Headers are short, so only the first few lines are considered.
  var start = 0, unknownAbove = 0;
  for (var i = 0; i < lines.length && i < 7; i++) {
    final line = lines[i];
    if (_isHeaderMarker(line)) {
      // Two or more product-like lines above the date mean the date is at
      // the bottom of a short receipt, not the end of a header.
      if (unknownAbove >= 2) break;
      start = i + 1;
      unknownAbove = 0;
    } else if (_hasLetter.hasMatch(line) && !_isNonProduct(line)) {
      // A product-looking line: with a price, or after a header marker, the
      // item list has begun. (One unknown store name before any marker does
      // not stop the scan.)
      if (_price.hasMatch(line) || start > 0) break;
      unknownAbove++;
    }
  }

  final result = <ReceiptItem>[];
  for (var i = start; i < lines.length; i++) {
    var line = lines[i];
    // Totals come after the items; stop once the item list has started.
    if (_totalsStart.hasMatch(line) && result.isNotEmpty) break;
    if (_isNonProduct(line)) continue;
    // Skip phone, tax-number and standalone quantity/price lines.
    if (!_hasLetter.hasMatch(line)) continue;
    line = line.replaceFirst(
      RegExp(
        r'\s+[%*]?\d{1,2}\s+[*]?\d+[.,]\d{2}\s*(TL|₺)?$',
        caseSensitive: false,
      ),
      '',
    );
    line = line.replaceFirst(
      RegExp(r'\s+[*]?\d+[.,]\d{2}\s*(TL|₺)?$', caseSensitive: false),
      '',
    );
    // A trailing VAT rate on its own, e.g. "DOMATES %1".
    line = line.replaceFirst(RegExp(r'\s+%\s?\d{1,2}$'), '');
    final count = RegExp(r'^(\d+)\s*[xX*]\s*').firstMatch(line);
    var quantity = '1 adet';
    if (count != null) {
      quantity = '${count.group(1)} adet';
      line = line.substring(count.end).trim();
    }
    // Need at least two letters to be a product name.
    if (_hasLetter.allMatches(line).length < 2) continue;
    if (line.length >= 2 && line.length <= 100) {
      result.add(ReceiptItem(line, quantity: quantity));
    }
  }
  return result;
}
