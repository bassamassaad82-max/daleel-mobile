import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'phone_utils.dart';

/// Shared "Call" / "WhatsApp" buttons for a provider, used on both the search
/// results list and the provider details screen. Lets a client skip the
/// booking form entirely and just reach out directly, since not everyone
/// wants to fill in a full booking request for a quick question.
class ContactButtons extends StatelessWidget {
  final String? phoneNumber;
  const ContactButtons({super.key, required this.phoneNumber});

  String get _digitsOnly => (phoneNumber ?? '').replaceAll(RegExp(r'[^0-9]'), '');

  Future<void> _call(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: phoneNumber);
    if (!await launchUrl(uri)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not start a call.')));
      }
    }
  }

  Future<void> _whatsapp(BuildContext context) async {
    final uri = Uri.parse('https://wa.me/${whatsAppNumber(phoneNumber)}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_digitsOnly.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: () => _whatsapp(context),
          icon: const FaIcon(FontAwesomeIcons.whatsapp, color: Colors.green),
          tooltip: 'WhatsApp',
        ),
        const SizedBox(width: 4),
        IconButton.filledTonal(
          onPressed: () => _call(context),
          icon: const Icon(Icons.call),
          tooltip: 'Call',
        ),
      ],
    );
  }
}
