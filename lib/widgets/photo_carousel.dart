import 'package:flutter/material.dart';

/// Swipeable photo album with a dot indicator; tapping a photo opens it
/// fullscreen. Shared between ExploreScreen (places) and NewsScreen
/// (articles) - both have a single cover photo plus an optional multi-photo
/// album, and should behave identically.
class PhotoCarousel extends StatefulWidget {
  final List<String> imageUrls;
  final double height;
  final BoxFit fit;
  const PhotoCarousel({super.key, required this.imageUrls, this.height = 200, this.fit = BoxFit.cover});

  @override
  State<PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<PhotoCarousel> {
  final _controller = PageController();
  int _index = 0;

  void _openFullscreen(int startIndex) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => FullscreenGallery(imageUrls: widget.imageUrls, initialIndex: startIndex),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _index = i),
            itemCount: widget.imageUrls.length,
            itemBuilder: (context, i) => GestureDetector(
              onTap: () => _openFullscreen(i),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(widget.imageUrls[i], fit: widget.fit, width: double.infinity),
              ),
            ),
          ),
        ),
        if (widget.imageUrls.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.imageUrls.length,
              (i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == _index ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class FullscreenGallery extends StatelessWidget {
  final List<String> imageUrls;
  final int initialIndex;
  const FullscreenGallery({super.key, required this.imageUrls, required this.initialIndex});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
      body: PageView.builder(
        controller: PageController(initialPage: initialIndex),
        itemCount: imageUrls.length,
        itemBuilder: (context, i) => InteractiveViewer(
          child: Center(child: Image.network(imageUrls[i])),
        ),
      ),
    );
  }
}
