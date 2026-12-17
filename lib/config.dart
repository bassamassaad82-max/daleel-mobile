// ============================================================================
// Points the app at the published backend (https://www.7ajtak.com), so
// the app works from any Android emulator/physical phone/network, not just
// your dev machine's LAN. No cleartext/network-security-config exceptions
// needed since this is a real https:// domain with a valid certificate.
//
// If you ever need to point back at a local ASP.NET Core instance for
// backend debugging instead, swap this for one of:
//   - Android emulator only  -> 'http://10.0.2.2:52034' (special alias the
//     emulator maps to your host machine's localhost)
//   - Physical phone on the same Wi-Fi as your PC -> your PC's LAN IP, e.g.
//     'http://192.168.1.23:52034' (run `ipconfig` on Windows to find it)
//   - iOS simulator (Mac only) -> 'http://localhost:52034' works directly
// ============================================================================
class ApiConfig {
  static const String baseUrl = 'https://www.7ajtak.com';

  /// Full address of a picture. The server may send only the path ("/uploads/..."),
  /// which a browser understands but the app does not.
  static String? image(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('http') ? url : '$baseUrl$url';
  }
}
