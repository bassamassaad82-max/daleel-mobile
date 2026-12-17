/// Lebanese phone-number helpers - same rules as the server's PhoneHelper.cs.

/// Arabic-Indic digits to 0-9 (Arabic keyboards), everything else unchanged.
String toLatinDigits(String text) {
  final out = StringBuffer();
  for (final r in text.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      out.writeCharCode(0x30 + r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      out.writeCharCode(0x30 + r - 0x06F0);
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

/// A typed price: accepts Arabic digits, "6,500" and the Arabic decimal mark. Null when it isn't a number.
double? parsePrice(String text) => double.tryParse(
    toLatinDigits(text).replaceAll('٫', '.').replaceAll(RegExp(r'[,٬\s\$]'), ''));

int? parseWholeNumber(String text) =>
    int.tryParse(toLatinDigits(text).replaceAll(RegExp(r'[,٬\s]'), ''));

/// Digits for a https://wa.me/ link. Local numbers get Lebanon's 961 code - without it
/// WhatsApp says the number doesn't exist.
String whatsAppNumber(String? phone) {
  final text = toLatinDigits(phone ?? '').trim();
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty || text.startsWith('+')) return digits;
  if (digits.startsWith('00')) return digits.substring(2);
  if (digits.startsWith('961') && digits.length > 8) return digits;
  final local = digits.replaceFirst(RegExp(r'^0+'), '');
  return (local.length == 7 || local.length == 8) ? '961$local' : digits;
}

/// Cover photo first, then the gallery, without repeats. Listings often have only a cover.
List<String> coverAndGallery(String? cover, Iterable<String?> gallery) {
  final urls = <String>{};
  for (final u in [cover, ...gallery]) {
    if (u != null && u.isNotEmpty) urls.add(u);
  }
  return urls.toList();
}
