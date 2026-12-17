import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../models/models.dart';
import 'sponsor_strip.dart';

/// Shared bottom section used on the home screen and other main feature
/// screens: the sponsor strip (if any sponsors are configured) followed by a
/// dark copyright/privacy band. Keeping this in one place means the two
/// stay visually identical everywhere instead of drifting apart over time.
class AppFooter extends StatelessWidget {
  final List<SponsorItem> sponsors;
  const AppFooter({super.key, required this.sponsors});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (sponsors.isNotEmpty)
          Container(
            width: double.infinity,
            color: Colors.white,
            child: SponsorStrip(sponsors: sponsors),
          ),
        SafeArea(
          top: false,
          child: Container(
            width: double.infinity,
            color: const Color(0xFF10221F),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '© ${DateTime.now().year} 7ajtak — Tripoli & North Lebanon',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => launchUrl(Uri.parse('${ApiConfig.baseUrl}/Privacy'), mode: LaunchMode.externalApplication),
                  child: const Text(
                    'Privacy Policy',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
