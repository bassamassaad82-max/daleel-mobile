import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'package:url_launcher/url_launcher.dart';
import '../auth_state.dart';

/// Read-only "Useful links" screen (روابط مفيدة). Links, e.g. the Order of
/// Physicians in Tripoli doctor directory, are managed only on the web admin
/// panel and read here from /api/useful-links.
class UsefulLinksScreen extends StatefulWidget {
  const UsefulLinksScreen({super.key});
  @override
  State<UsefulLinksScreen> createState() => _UsefulLinksScreenState();
}

class _UsefulLinksScreenState extends State<UsefulLinksScreen> {
  List<Map<String, dynamic>> _links = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await auth.api.usefulLinks();
      setState(() => _links = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList());
    } catch (e) {
      setState(() => _error = 'تعذّر تحميل الروابط. / Could not load links.');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _call(String phone) async {
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('روابط مفيدة / Useful links')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_error!),
                    TextButton(onPressed: _load, child: const Text('Retry')),
                  ]),
                )
              : _links.isEmpty
                  ? const Center(child: Text('لا توجد روابط بعد. / No links yet.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: _links.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _tile(_links[i]),
                      ),
                    ),
    );
  }

  Widget _tile(Map<String, dynamic> l) {
    final titleAr = (l['titleAr'] ?? '') as String;
    final titleEn = l['titleEn'] as String?;
    final descAr = l['descriptionAr'] as String?;
    final descEn = l['descriptionEn'] as String?;
    final phone = l['phone'] as String?;
    final url = (l['url'] ?? '') as String;
    final cat = (l['categoryAr'] ?? l['categoryEn']) as String?;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (cat != null && cat.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(cat, style: const TextStyle(fontSize: 11.5, color: Color(0xFF0F766E), fontWeight: FontWeight.w700)),
              ),
            Text(titleAr, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
            if (titleEn != null && titleEn.isNotEmpty)
              Text(titleEn, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
            if (descAr != null && descAr.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(descAr, style: const TextStyle(fontSize: 13))),
            if (descEn != null && descEn.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 2), child: Text(descEn, style: TextStyle(fontSize: 12, color: Colors.grey.shade600))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              FilledButton.icon(
                onPressed: () => _open(url),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('فتح / Open'),
              ),
              if (phone != null && phone.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _call(phone),
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: Text(phone, textDirection: TextDirection.ltr),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}
