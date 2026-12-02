import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/pantry_item.dart';
import '../pantry_controller.dart';
import '../rules.dart';
import '../theme.dart';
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

  Future<void> _edit(BuildContext context, PantryItem item) async {
    final updated = await Navigator.push<PantryItem>(
      context,
      MaterialPageRoute(builder: (_) => FormScreen(existing: item)),
    );
    if (updated != null) controller.update(updated);
  }

  /// Destructive action -> confirmation dialog (lecture 2). Only the Delete
  /// button removes the item; Cancel or tapping outside does nothing.
  Future<void> _delete(BuildContext context, PantryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${item.name}?'),
        content: const Text('This item will be removed from your pantry.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    controller.remove(item.id);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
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

        return Scaffold(
          appBar: AppBar(title: const Text('Item details')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header: big status so the most important info comes first.
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(statusIcon(status), color: color, size: 40),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            days < 0
                                ? 'Expired ${daysText(days)}'
                                : 'Expires ${daysText(days)}',
                            style: TextStyle(color: color, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    _row(Icons.fastfood_outlined, 'Name', item.name),
                    _row(
                      Icons.event,
                      'Expiry date',
                      DateFormat('EEE d MMM yyyy').format(item.expiry),
                    ),
                    _row(Icons.hourglass_bottom, 'Days left', daysText(days)),
                    _row(Icons.flag_outlined, 'Status', statusLabel(status)),
                    _row(
                      Icons.payments_outlined,
                      'Price',
                      formatPrice(item.price),
                    ),
                    _row(Icons.qr_code, 'Barcode', item.barcode ?? '—'),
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
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _edit(context, item),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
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

  Widget _row(IconData icon, String label, String value) => ListTile(
    leading: Icon(icon),
    title: Text(label, style: TextStyle(color: Colors.grey.shade700)),
    trailing: Text(
      value,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
    ),
  );
}
