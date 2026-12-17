import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../config.dart';
import '../models/models.dart';

/// Shareable provider business card with a QR code that opens the provider's
/// public page on 7ajtak. Mirrors the web page /ProviderProfile/Card.
class ProviderCardScreen extends StatefulWidget {
  final MyProviderProfile profile;
  final String name;
  const ProviderCardScreen({super.key, required this.profile, required this.name});

  @override
  State<ProviderCardScreen> createState() => _ProviderCardScreenState();
}

class _ProviderCardScreenState extends State<ProviderCardScreen> {
  final GlobalKey _cardKey = GlobalKey();
  static const Color _teal = Color(0xFF0F766E);
  static const Color _dark = Color(0xFF0B4F4A);

  String get _url => '${ApiConfig.baseUrl}/Providers/Details/${widget.profile.providerProfileId}';

  Future<File> _renderToFile() async {
    final boundary = _cardKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
    final Uint8List bytes = data!.buffer.asUint8List();
    final file = File('${Directory.systemTemp.path}/7ajtak-card.png');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> _share() async {
    try {
      final file = await _renderToFile();
      await Share.shareXFiles(
        [XFile(file.path)],
        text: '${widget.name} - 7ajtak\n$_url',
      );
    } catch (_) {
      await Share.share('${widget.name} - 7ajtak\n$_url');
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied · تم نسخ الرابط')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final cats = p.services.map((s) => s.categoryName).where((n) => n.isNotEmpty).toSet().take(4).toList();
    final photo = p.profilePhotoUrl == null
        ? null
        : (p.profilePhotoUrl!.startsWith('http') ? p.profilePhotoUrl! : '${ApiConfig.baseUrl}${p.profilePhotoUrl}');
    final city = p.city + (p.area.isNotEmpty ? ' - ${p.area}' : '');

    return Scaffold(
      appBar: AppBar(title: const Text('My card · بطاقتي')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            RepaintBoundary(
              key: _cardKey,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_teal, _dark]),
                ),
                child: Column(
                  children: [
                    const Text('حاجتك · 7ajtak',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                      child: Column(
                        children: [
                          Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(color: _teal, shape: BoxShape.circle),
                              child: CircleAvatar(
                                radius: 46,
                                backgroundColor: const Color(0xFFE6F0EE),
                                backgroundImage: photo != null ? NetworkImage(photo) : null,
                                child: photo == null
                                    ? Text(
                                        widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                                        style: const TextStyle(fontSize: 36, color: _teal, fontWeight: FontWeight.bold),
                                      )
                                    : null,
                              ),
                          ),
                          const SizedBox(height: 12),
                          Column(
                              children: [
                                Text(widget.name,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF12302D))),
                                if (cats.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(cats.join(' • '),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 14, color: _teal, fontWeight: FontWeight.w600)),
                                ],
                                if (city.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text('📍 $city', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                                ],
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: const Color(0xFFD5E4E1), width: 2),
                                  ),
                                  child: QrImageView(
                                    data: _url,
                                    version: QrVersions.auto,
                                    size: 200,
                                    backgroundColor: Colors.white,
                                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _dark),
                                    dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: _dark),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Text('امسح الرمز للتواصل معي',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF12302D))),
                                Text('Scan to contact me', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                                const SizedBox(height: 6),
                                Text(_url.replaceFirst(RegExp(r'^https?://'), ''),
                                    style: const TextStyle(fontSize: 11, color: _teal)),
                              ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _share,
                icon: const Icon(Icons.share),
                label: const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Share card · مشاركة')),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _copy,
                icon: const Icon(Icons.link),
                label: const Text('Copy link · نسخ الرابط'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
