import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../currency.dart';
import '../models/pantry_item.dart';
import '../pantry_controller.dart';
import '../rules.dart';
import '../theme.dart';
import '../widgets/product_image.dart';
import 'form_screen.dart';

/// Shows every field of one item, with Edit and Delete buttons.
class DetailScreen extends StatelessWidget {
  final PantryController controller;
  final String itemId;
  const DetailScreen({
    super.key,
    required this.controller,
    required this.itemId,
  });

  /// Reuses the Add/Edit form with the fields pre-filled.
  Future<void> _edit(BuildContext context, PantryItem item) async {
    final updated = await Navigator.push<PantryItem>(
      context,
      MaterialPageRoute(builder: (_) => FormScreen(existing: item)),
    );
    if (updated == null) return;
    await controller.update(updated); // saved + list refreshed
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Changes saved')));
  }

  /// Destructive action -> confirmation dialog (lecture 2). Only the Delete
  /// button removes the item; Cancel or tapping outside does nothing.
  Future<void> _delete(BuildContext context, PantryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: dangerRed.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: dangerRed,
            size: 30,
          ),
        ),
        title: Text('Delete ${item.name}?'),
        content: const Text(
          'This item will be removed from your pantry.',
          textAlign: TextAlign.center,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: ink,
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: dangerRed,
                  ),
                  child: const Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await controller.remove(item.id);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context); // back to the list
    // Undo lets the user recover from a slip (lecture 2: "provide undo").
    messenger.showSnackBar(
      SnackBar(
        content: Text('${item.name} deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => controller.add(item),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final item = controller.findById(itemId);
        if (item == null) return const Scaffold(); // just deleted
        final days = daysLeft(item.expiry, DateTime.now());
        final status = statusFor(days);
        final color = statusColor(status);
        final dateText = DateFormat('EEE d MMM yyyy').format(item.expiry);

        return Scaffold(
          appBar: AppBar(title: const Text('Product details')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // Product photo at the top, when there is one.
              if (item.imageUrl != null) ...[
                SoftCard(
                  padding: const EdgeInsets.all(12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 200,
                      width: double.infinity,
                      child: Image.network(
                        item.imageUrl!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text(
                            'Photo not available offline',
                            style: TextStyle(color: muted),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              // Hero card: the most important information first.
              SoftCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ProductAvatar(
                          name: item.name,
                          imageUrl: item.imageUrl,
                          size: 72,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatPrice(item.price, item.currency),
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.event_rounded, color: color, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              days < 0
                                  ? 'Expired ${daysText(days)}'
                                  : 'Expires ${daysText(days)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          StatusBadge(status),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // The barcode drawn as an image, so it can be scanned again.
              if (item.barcode != null) ...[
                const SectionLabel('Barcode'),
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  child: Center(child: BarcodeView(item.barcode!, height: 70)),
                ),
              ],
              const SectionLabel('Information'),
              SoftCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    _row(Icons.fastfood_outlined, 'Name', item.name),
                    _divider(),
                    _row(Icons.event_rounded, 'Expiry date', dateText),
                    _divider(),
                    _row(
                      Icons.hourglass_bottom_rounded,
                      'Days remaining',
                      daysText(days),
                    ),
                    _divider(),
                    _row(Icons.flag_outlined, 'Status', statusLabel(status)),
                    _divider(),
                    _row(
                      Icons.payments_outlined,
                      'Price',
                      formatPrice(item.price, item.currency),
                    ),
                    if (item.currency != defaultCurrency) ...[
                      _divider(),
                      _row(
                        Icons.currency_exchange_rounded,
                        'In USD',
                        '≈ ${formatPrice(convert(item.price, item.currency, defaultCurrency))}',
                      ),
                    ],
                    _divider(),
                    _row(Icons.qr_code_rounded, 'Barcode', item.barcode ?? '—'),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  // Delete is away from Edit and styled differently, so the
                  // two actions are not confused (lecture 2: motor errors).
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _delete(context, item),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Delete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: dangerRed,
                        side: const BorderSide(color: dangerRed),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _edit(context, item),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _divider() =>
      const Divider(height: 1, indent: 56, endIndent: 16, color: line);

  /// One "label ........ value" line. The value shrinks with "…" if long.
  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Icon(icon, color: brandGreen),
        const SizedBox(width: 16),
        Text(label, style: const TextStyle(color: muted)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: ink,
            ),
          ),
        ),
      ],
    ),
  );
}
