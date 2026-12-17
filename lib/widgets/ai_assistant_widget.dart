import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../screens/cars_screen.dart';
import '../screens/properties_screen.dart';
import '../screens/rentals_screen.dart';
import '../screens/provider_details_screen.dart';
import '../screens/news_screen.dart';
import '../screens/jobs_screen.dart';
import '../screens/explore_screen.dart';

/// Mobile counterpart of the web AI chat widget - a small floating button
/// that, once tapped, opens a chat sheet. Hidden entirely unless the server
/// says the assistant is on (Admin > AI Assistant + an API key configured -
/// see ApiService.aiAssistantEnabled). Reuses the exact same backend
/// endpoint (/api/assistant/ask) as the website, so the answers and the
/// "matching results" grounding behave identically on both platforms.
class AiAssistantButton extends StatefulWidget {
  const AiAssistantButton({super.key});

  @override
  State<AiAssistantButton> createState() => _AiAssistantButtonState();
}

class _AiAssistantButtonState extends State<AiAssistantButton> {
  bool _checked = false;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkEnabled());
  }

  Future<void> _checkEnabled() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final enabled = await auth.api.aiAssistantEnabled();
      if (mounted) setState(() { _enabled = enabled; _checked = true; });
    } catch (_) {
      if (mounted) setState(() => _checked = true);
      // Non-fatal - button just stays hidden if the status check fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked || !_enabled) return const SizedBox.shrink();
    return FloatingActionButton(
      heroTag: 'aiAssistantFab',
      backgroundColor: Theme.of(context).colorScheme.primary,
      onPressed: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const _AiAssistantSheet(),
      ),
      child: const Icon(Icons.chat_bubble, color: Colors.white),
    );
  }
}

class _ChatEntry {
  final String role; // "user" or "assistant"
  final String content;
  _ChatEntry(this.role, this.content);
}

class _AiAssistantSheet extends StatefulWidget {
  const _AiAssistantSheet();

  @override
  State<_AiAssistantSheet> createState() => _AiAssistantSheetState();
}

class _AiAssistantSheetState extends State<_AiAssistantSheet> {
  final List<_ChatEntry> _messages = [
    _ChatEntry('assistant',
        'Hi! I can help you find services, accommodations, cars, properties, or anything else on 7ajtak. What are you looking for?'),
  ];
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);

    setState(() {
      _messages.add(_ChatEntry('user', text));
      _controller.clear();
      _sending = true;
    });
    _scrollToBottom();

    try {
      final history = _messages
          .where((m) => m != _messages.last) // exclude the message we just added, sent separately
          .skip(_messages.length > 9 ? _messages.length - 9 : 0)
          .map((m) => {'role': m.role, 'content': m.content})
          .toList();
      final reply = await auth.api.aiAssistantAsk(text, history);
      if (mounted) setState(() => _messages.add(_ChatEntry('assistant', reply)));
    } catch (_) {
      if (mounted) setState(() => _messages.add(_ChatEntry('assistant', "Sorry, I couldn't reach the assistant. Please try again.")));
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  // Finds internal listing links the backend included in its answer (e.g.
  // "/Cars/Details/14") and turns them into tappable chips below the message
  // that fetch the real item and open the matching details screen - same
  // idea as the web widget's clickable links, adapted to native navigation.
  List<_FoundLink> _extractLinks(String text) {
    final pattern = RegExp(r'/(Cars|Properties|Rentals|Providers|Places|Jobs|News)/Details/(\d+)');
    return pattern.allMatches(text).map((m) => _FoundLink(m.group(1)!, int.parse(m.group(2)!))).toList();
  }

  Future<void> _openLink(_FoundLink link) async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      switch (link.category) {
        case 'Cars':
          final item = await auth.api.carDetails(link.id);
          if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: item)));
          break;
        case 'Properties':
          final item = await auth.api.propertyDetails(link.id);
          if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => PropertyDetailsScreen(listing: item)));
          break;
        case 'Rentals':
          final item = await auth.api.rentalDetails(link.id);
          if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => RentalDetailsScreen(listing: item)));
          break;
        case 'Providers':
          if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProviderDetailsScreen(providerProfileId: link.id)));
          break;
        case 'News':
          final item = await auth.api.newsDetails(link.id);
          if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => NewsDetailsScreen(article: item)));
          break;
        case 'Jobs':
          final item = await auth.api.jobDetails(link.id);
          if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => JobDetailsScreen(job: item)));
          break;
        case 'Places':
          // No standalone details screen for a single place exists yet on
          // mobile (only an in-list bottom sheet) - open the Explore list
          // instead, which is still a useful landing spot.
          if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExploreScreen()));
          break;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open that listing right now.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaHeight = MediaQuery.of(context).size.height;
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scrollCtrl) => Container(
        height: mediaHeight * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.smart_toy, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('7ajtak Assistant', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final m = _messages[index];
                  final isUser = m.role == 'user';
                  final links = isUser ? <_FoundLink>[] : _extractLinks(m.content);
                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isUser ? Theme.of(context).colorScheme.primary : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.content,
                            style: TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 13.5),
                          ),
                          if (links.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: links
                                    .map((l) => ActionChip(
                                          label: const Text('View details', style: TextStyle(fontSize: 12)),
                                          avatar: const Icon(Icons.open_in_new, size: 14),
                                          onPressed: () => _openLink(l),
                                        ))
                                    .toList(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_sending)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Typing...', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic, fontSize: 12)),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: const InputDecoration(
                          hintText: 'Ask a question...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoundLink {
  final String category;
  final int id;
  _FoundLink(this.category, this.id);
}
