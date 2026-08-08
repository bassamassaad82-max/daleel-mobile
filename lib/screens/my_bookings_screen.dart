import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../models/models.dart';

/// Shows the client's own bookings, or - if logged in as a Provider - the
/// booking requests assigned to them (equivalent of the web's MyOrders page),
/// with a status-update action for providers.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});
  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<BookingItem> _bookings = [];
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
      final bookings = auth.isProvider ? await auth.api.myOrders() : await auth.api.myBookings();
      setState(() => _bookings = bookings);
    } catch (e) {
      setState(() => _error = 'Could not load bookings.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(BookingItem b, String status) async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      await auth.api.updateBookingStatus(b.id, status);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not update status.')));
    }
  }

  Future<void> _rate(BookingItem b) async {
    int rating = 5;
    final commentController = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Rate this provider'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final starValue = i + 1;
                  return IconButton(
                    icon: Icon(
                      starValue <= rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () => setDialogState(() => rating = starValue),
                  );
                }),
              ),
              TextField(
                controller: commentController,
                decoration: const InputDecoration(labelText: 'Comment (optional)'),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Submit')),
          ],
        ),
      ),
    );

    if (submitted != true) return;

    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      await auth.api.rateBooking(b.id, rating, commentController.text.trim().isEmpty ? null : commentController.text.trim());
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks for your review!')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not submit review.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    return Scaffold(
      appBar: AppBar(title: Text(auth.isProvider ? 'Booking requests' : 'My bookings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : _bookings.isEmpty
                  ? const Center(child: Text('Nothing here yet.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        itemCount: _bookings.length,
                        itemBuilder: (context, index) {
                          final b = _bookings[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(child: Text(b.serviceTitle, style: const TextStyle(fontWeight: FontWeight.bold))),
                                      Chip(label: Text(b.status)),
                                    ],
                                  ),
                                  Text(auth.isProvider ? 'from ${b.clientName}' : 'with ${b.providerName}'),
                                  if (auth.isProvider && b.clientPhone != null) Text('Phone: ${b.clientPhone}'),
                                  Text('\$${b.agreedPriceUsd.toStringAsFixed(2)}'),
                                  if (auth.isProvider && b.status != 'Completed' && b.status != 'Cancelled') ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        if (b.status == 'PendingAcceptance')
                                          ElevatedButton(onPressed: () => _updateStatus(b, 'Accepted'), child: const Text('Accept')),
                                        if (b.status == 'Accepted')
                                          ElevatedButton(onPressed: () => _updateStatus(b, 'InProgress'), child: const Text('Start')),
                                        if (b.status == 'InProgress')
                                          ElevatedButton(onPressed: () => _updateStatus(b, 'Completed'), child: const Text('Complete')),
                                      ],
                                    ),
                                  ],
                                  if (!auth.isProvider && b.status == 'Completed') ...[
                                    const SizedBox(height: 8),
                                    if (b.reviewRating == null)
                                      OutlinedButton.icon(
                                        onPressed: () => _rate(b),
                                        icon: const Icon(Icons.star, size: 18),
                                        label: const Text('Rate this provider'),
                                      )
                                    else
                                      Row(
                                        children: [
                                          ...List.generate(
                                              5,
                                              (i) => Icon(
                                                    i < b.reviewRating! ? Icons.star : Icons.star_border,
                                                    size: 16,
                                                    color: Colors.amber,
                                                  )),
                                          const SizedBox(width: 6),
                                          const Text('You rated this booking', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                        ],
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
