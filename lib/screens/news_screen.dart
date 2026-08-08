import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../models/models.dart';
import '../widgets/photo_carousel.dart';

const Map<String, String> _newsCategoryLabels = {
  'Municipality': 'البلدية',
  'Events': 'الفعاليات',
  'Infrastructure': 'البنية التحتية',
  'Culture': 'الثقافة',
  'Announcements': 'إعلانات',
  'Other': 'أخرى',
};

const Map<String, IconData> _newsCategoryIcons = {
  'Municipality': Icons.account_balance,
  'Events': Icons.event,
  'Infrastructure': Icons.construction,
  'Culture': Icons.palette,
  'Announcements': Icons.campaign,
  'Other': Icons.article,
};

String? _fullNewsImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

/// Read-only "Tripoli News & Events" tab. Content is managed only through the
/// web admin panel - there is intentionally no add/edit/delete here, per the
/// requirement that news administration stays a web-only responsibility.
class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});
  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  List<NewsItem> _articles = [];
  String? _selectedCategory;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    setState(() => _loading = true);
    try {
      final articles = await auth.api.news(category: _selectedCategory);
      setState(() => _articles = articles);
    } catch (e) {
      setState(() => _error = 'Could not load news.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('News & Events')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: const Text('الكل'),
                    selected: _selectedCategory == null,
                    onSelected: (_) {
                      setState(() => _selectedCategory = null);
                      _load();
                    },
                  ),
                ),
                ..._newsCategoryLabels.entries.map((e) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: _selectedCategory == e.key,
                        onSelected: (_) {
                          setState(() => _selectedCategory = e.key);
                          _load();
                        },
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : _articles.isEmpty
                        ? const Center(child: Text('No news yet.'))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _articles.length,
                              itemBuilder: (context, index) {
                                final n = _articles[index];
                                final imageUrl = _fullNewsImageUrl(n.imageUrl);
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
                                      child: imageUrl == null ? Icon(_newsCategoryIcons[n.category] ?? Icons.article) : null,
                                    ),
                                    title: Directionality(textDirection: TextDirection.rtl, child: Text(n.title)),
                                    subtitle: Text(
                                      '${_newsCategoryLabels[n.category] ?? n.category} · ${n.publishedAtUtc.toLocal().toString().split(' ').first}',
                                    ),
                                    onTap: () => Navigator.of(context)
                                        .push(MaterialPageRoute(builder: (_) => NewsDetailsScreen(article: n))),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class NewsDetailsScreen extends StatelessWidget {
  final NewsItem article;
  const NewsDetailsScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    // Prefer the full album; fall back to the single cover photo if there's no album yet.
    final albumUrls = article.photos.map((p) => _fullNewsImageUrl(p.url)!).toList();
    final fallbackCover = _fullNewsImageUrl(article.imageUrl);
    final images = albumUrls.isNotEmpty ? albumUrls : (fallbackCover != null ? [fallbackCover] : <String>[]);

    return Scaffold(
      appBar: AppBar(title: Text(article.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty) PhotoCarousel(imageUrls: images),
          const SizedBox(height: 12),
          Chip(label: Text(_newsCategoryLabels[article.category] ?? article.category)),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(article.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          Text(
            article.publishedAtUtc.toLocal().toString().split(' ').first,
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Directionality(textDirection: TextDirection.rtl, child: Text(article.body)),
        ],
      ),
    );
  }
}
