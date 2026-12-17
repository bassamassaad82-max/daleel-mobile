import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'package:url_launcher/url_launcher.dart';
import '../auth_state.dart';
import '../config.dart';
import '../models/models.dart';
import '../phone_utils.dart';

const List<String> _jobTypes = ['FullTime', 'PartTime', 'Internship', 'Freelance', 'Temporary'];

String? _fullJobImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

/// Read-only "Employment in Tripoli" tab. Postings are managed only through
/// the web admin panel - there is intentionally no add/edit/delete here.
/// Title/company/description may be English or Arabic per-posting, so text
/// is NOT wrapped in a forced Directionality - Flutter's default text
/// rendering already auto-detects RTL/LTR per run of text reasonably well.
class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});
  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  List<JobItem> _jobs = [];
  String? _selectedType;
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
      final jobs = await auth.api.jobs(type: _selectedType);
      setState(() => _jobs = jobs);
    } catch (e) {
      setState(() => _error = 'Could not load job postings.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Employment')),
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
                    label: const Text('All'),
                    selected: _selectedType == null,
                    onSelected: (_) {
                      setState(() => _selectedType = null);
                      _load();
                    },
                  ),
                ),
                ..._jobTypes.map((t) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(t),
                        selected: _selectedType == t,
                        onSelected: (_) {
                          setState(() => _selectedType = t);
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
                    : _jobs.isEmpty
                        ? const Center(child: Text('No job postings right now.'))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _jobs.length,
                              itemBuilder: (context, index) {
                                final j = _jobs[index];
                                final imageUrl = _fullJobImageUrl(j.imageUrl);
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
                                      child: imageUrl == null ? const Icon(Icons.work) : null,
                                    ),
                                    title: Text(j.title),
                                    subtitle: Text('${j.companyName} · ${j.area} · ${j.type}'),
                                    onTap: () => Navigator.of(context)
                                        .push(MaterialPageRoute(builder: (_) => JobDetailsScreen(job: j))),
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

class JobDetailsScreen extends StatelessWidget {
  final JobItem job;
  const JobDetailsScreen({super.key, required this.job});

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _fullJobImageUrl(job.imageUrl);
    return Scaffold(
      appBar: AppBar(title: Text(job.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(imageUrl, height: 180, width: double.infinity, fit: BoxFit.cover),
            ),
          const SizedBox(height: 12),
          Chip(label: Text(job.type)),
          const SizedBox(height: 8),
          Text(job.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('${job.companyName} · ${job.area}', style: const TextStyle(color: Colors.grey)),
          if (job.salaryRange != null) ...[
            const SizedBox(height: 8),
            Chip(label: Text(job.salaryRange!), backgroundColor: Colors.grey.shade200),
          ],
          const SizedBox(height: 4),
          Text(
            'Posted ${job.postedAtUtc.toLocal().toString().split(' ').first}'
            '${job.expiresAtUtc != null ? " · apply by ${job.expiresAtUtc!.toLocal().toString().split(' ').first}" : ""}',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Text(job.description),
          if (job.applyInstructions != null && job.applyInstructions!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.send, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(job.applyInstructions!)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            children: [
              if (job.contactWhatsApp != null)
                ElevatedButton.icon(
                  onPressed: () => _open('https://wa.me/${whatsAppNumber(job.contactWhatsApp)}'),
                  icon: const FaIcon(FontAwesomeIcons.whatsapp),
                  label: const Text('WhatsApp'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                ),
              if (job.contactPhone != null)
                OutlinedButton.icon(
                  onPressed: () => _open('tel:${job.contactPhone}'),
                  icon: const Icon(Icons.call),
                  label: const Text('Call'),
                ),
              if (job.contactEmail != null)
                OutlinedButton.icon(
                  onPressed: () => _open('mailto:${job.contactEmail}'),
                  icon: const Icon(Icons.email),
                  label: const Text('Email'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
