import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../listing_kind.dart';

const Color _amber = Color(0xFFFFC107);
const Color _ink = Color(0xFF1E293B);
const Color _brand = Color(0xFF0F766E);

/// Always-visible yellow "Add listing" button.
/// With [kind] it opens that form directly (Properties, Cars... screens). Without it, it opens
/// the list of choices with the account's own types first.
class AddListingButton extends StatelessWidget {
  final ListingKind? kind;
  const AddListingButton({super.key, this.kind});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'addListing_${kind?.name ?? 'any'}',
      backgroundColor: _amber,
      foregroundColor: _ink,
      onPressed: () => kind == null ? showAddListingSheet(context) : openAddListing(context, kind!),
      icon: const Icon(Icons.add),
      label: Text(kind?.addAr ?? 'أضف إعلان', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }
}

void showAddListingSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('ماذا تريد أن تضيف؟', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            ListingKindList(onPick: (kind) {
              Navigator.of(sheetContext).pop();
              openAddListing(context, kind);
            }),
          ],
        ),
      ),
    ),
  );
}

/// The five choices as big rows; the account's own types are highlighted and come first.
class ListingKindList extends StatelessWidget {
  final ValueChanged<ListingKind> onPick;
  const ListingKindList({super.key, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: [
          for (final kind in ListingKind.sortedFor(auth)) _row(kind, kind.isMine(auth)),
        ],
      ),
    );
  }

  Widget _row(ListingKind kind, bool mine) {
    final fg = mine ? Colors.white : _ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: mine ? _brand : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: mine ? _brand : const Color(0xFFD5DEE8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          minTileHeight: 72,
          onTap: () => onPick(kind),
          leading: Icon(kind.icon, size: 30, color: mine ? Colors.white : _brand),
          title: Text(kind.addAr, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17, color: fg)),
          subtitle: Text(kind.hintAr, style: TextStyle(fontSize: 13.5, color: mine ? Colors.white : const Color(0xFF52606F))),
          trailing: Icon(Icons.chevron_right, color: mine ? Colors.white : const Color(0xFF8494A7)),
        ),
      ),
    );
  }
}

/// Home-screen strip shown after login: one button per type this account posts.
class MyAddButtons extends StatelessWidget {
  const MyAddButtons({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    final mine = ListingKind.values.where((k) => k.isMine(auth)).toList();
    final style = FilledButton.styleFrom(
      backgroundColor: _amber,
      foregroundColor: _ink,
      minimumSize: const Size.fromHeight(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: [
          if (mine.isEmpty)
            FilledButton.icon(
              style: style,
              onPressed: () => showAddListingSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('أضف إعلانك مجاناً'),
            ),
          for (final kind in mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.icon(
                style: style,
                onPressed: () => openAddListing(context, kind),
                icon: const Icon(Icons.add),
                label: Text(kind.addAr),
              ),
            ),
        ],
      ),
    );
  }
}
