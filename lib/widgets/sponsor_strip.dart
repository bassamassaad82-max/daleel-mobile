import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../models/models.dart';

String _fullLogoUrl(String url) => url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';

/// "Our Sponsors" logo strip shown on the home screen, below the category
/// row. Read-only - sponsors are entered exclusively via the web admin panel.
/// Tapping a logo opens its website (if set) in an external browser.
///
/// Styled like the "trusted by / as featured in" partner strips common in
/// polished consumer apps: a softly-tinted section band, a small uppercase
/// label, and each logo sitting on its own white card with a subtle shadow
/// so it reads as a curated partner list rather than a loose row of images.
class SponsorStrip extends StatelessWidget {
  final List<SponsorItem> sponsors;
  /// When true, renders for a dark background (e.g. the bottom footer) -
  /// lighter label text and card colors tuned for contrast.
  final bool dark;
  const SponsorStrip({super.key, required this.sponsors, this.dark = false});

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (sponsors.isEmpty) return const SizedBox.shrink();

    final labelColor = dark ? Colors.white60 : Colors.grey.shade600;
    final bandColor = dark ? Colors.white.withOpacity(0.04) : const Color(0xFFF3F7F6);
    final cardColor = dark ? Colors.white.withOpacity(0.08) : Colors.white;

    return Container(
      width: double.infinity,
      color: bandColor,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'OUR SPONSORS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: sponsors.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final s = sponsors[index];
                final hasSite = s.websiteUrl != null && s.websiteUrl!.isNotEmpty;
                return GestureDetector(
                  onTap: hasSite ? () => _open(s.websiteUrl!) : null,
                  child: Container(
                    width: 110,
                    padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: s.name.toLowerCase().contains('municipality') ? 3 : 12),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: dark
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Image.network(
                      _fullLogoUrl(s.logoUrl),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.image_not_supported_outlined,
                        size: 24,
                        color: dark ? Colors.white38 : Colors.grey.shade400,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
