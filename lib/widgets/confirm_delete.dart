import 'package:flutter/material.dart';

/// Asks before deleting one of the user's own listings, deletes it, and says so if it failed.
/// Returns true when it was deleted.
Future<bool> confirmDelete(BuildContext context, String title, Future<void> Function() delete) async {
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('حذف الإعلان؟ / Delete listing?'),
      content: Text('«$title»\nلا يمكن التراجع عن الحذف. / This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء / Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('حذف / Delete', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  try {
    await delete();
    messenger.showSnackBar(const SnackBar(content: Text('تم حذف الإعلان. / Listing deleted.')));
    return true;
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('تعذّر الحذف، حاول مرة أخرى. / Could not delete, please try again.')));
    return false;
  }
}
