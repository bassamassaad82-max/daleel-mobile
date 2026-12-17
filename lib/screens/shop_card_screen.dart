import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../config.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';

/// Shareable card with a QR code that opens the public page listing ALL of a
/// seller's / agent's / host's items (website: /shop/{userId}). Mirrors /my-shop-card.
class ShopCardScreen extends StatefulWidget {
  final String name;
  final String url;
  final String subtitle;
  const ShopCardScreen({super.key, required this.name, required this.url, required this.subtitle});

  @override
  State<ShopCardScreen> createState() => _ShopCardScreenState();
}

class _ShopCardScreenState extends State<ShopCardScreen> {
  final GlobalKey _cardKey = GlobalKey();
  static const Color _teal = Color(0xFF0F766E);
  static const Color _dark = Color(0xFF0B4F4A);

  String get _url => widget.url;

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
    return Scaffold(
      appBar: AppBar(title: const Text('My shop card · بطاقة معروضاتي')),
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
                                child: Text(
                                        widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                                        style: const TextStyle(fontSize: 36, color: _teal, fontWeight: FontWeight.bold),
                                      ),
                              ),
                          ),
                          const SizedBox(height: 12),
                          Column(
                              children: [
                                Text(widget.name,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF12302D))),
                                if (widget.subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(widget.subtitle,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 14, color: _teal, fontWeight: FontWeight.w600)),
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
                                const Text('امسح الرمز لمشاهدة كل معروضاتي',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF12302D))),
                                Text('Scan to see all my listings', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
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

/// Opens the signed-in seller's / agent's / host's QR card (all their items).
void openShopCard(BuildContext context) {
  final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
  final parts = <String>[
    if (auth.isSeller) 'سيارات · السوق',
    if (auth.isAgent) 'عقارات',
    if (auth.isHost) 'إقامات',
  ];
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => ShopCardScreen(
      name: auth.fullName ?? '',
      url: '${ApiConfig.baseUrl}/shop/${auth.userId}',
      subtitle: parts.join(' • '),
    ),
  ));
}
