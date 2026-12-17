import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Small floating WhatsApp button for contacting the site admin - support,
/// advertising inquiries, etc. Mirrors the web version (see
/// wwwroot/css/site.css .whatsapp-float and _Layout.cshtml), same number and
/// pre-filled greeting. Always visible (not tied to any admin on/off toggle),
/// unlike AiAssistantButton.
class WhatsAppButton extends StatelessWidget {
  const WhatsAppButton({super.key});

  static const _phoneNumber = '96171769802';
  static const _greeting = 'Hello, I have a question about 7ajtak';

  /// Opens a chat with support with [message] already typed (help with sign-up, forgotten password...).
  static Future<void> openChat(String message) async {
    final uri = Uri.parse('https://wa.me/$_phoneNumber?text=${Uri.encodeComponent(message)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'whatsappButton',
      backgroundColor: const Color(0xFF25D366),
      onPressed: () => openChat(_greeting),
      child: const FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white),
    );
  }
}
