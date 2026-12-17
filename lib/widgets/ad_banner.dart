import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/ad_details_screen.dart';

/// Auto-rotating banner carousel shown at the top of the home/search screen.
/// Read-only - ads are entered exclusively via the web admin panel. Tapping a
/// banner opens its in-platform details page (AdDetailsScreen) - name,
/// address, description and a photo gallery - instead of jumping straight to
/// an external LinkUrl (LinkUrl is still offered there as a secondary
/// "Visit website" button).
class AdBanner extends StatefulWidget {
  final List<AdItem> ads;
  const AdBanner({super.key, required this.ads});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    if (widget.ads.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!mounted) return;
        _page = (_page + 1) % widget.ads.length;
        _controller.animateToPage(_page, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _open(BuildContext context, AdItem ad) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdDetailsScreen(ad: ad)));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ads.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 140,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.ads.length,
            onPageChanged: (i) => _page = i,
            itemBuilder: (context, index) {
              final ad = widget.ads[index];
              return GestureDetector(
                onTap: () => _open(context, ad),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      ad.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade300),
                    ),
                  ),
                ),
              );
            },
          ),
          if (widget.ads.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.ads.length,
                  (i) => AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final active = _page == i;
                      return Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? Colors.white : Colors.white54,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
