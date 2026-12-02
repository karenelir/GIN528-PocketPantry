import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../pantry_controller.dart';
import '../rules.dart';
import '../theme.dart';
import 'detail_screen.dart';
import 'form_screen.dart';
import 'legal_screen.dart';

/// Main screen: the sorted list of items with a summary at the top.
class ListScreen extends StatelessWidget {
  final PantryController controller;
  const ListScreen({super.key, required this.controller});

  Future<void> _openAdd(BuildContext context) async {
    final item = await Navigator.push<PantryItem>(
      context,
      MaterialPageRoute(builder: (_) => FormScreen()),
    );
    if (item == null || !context.mounted) return;
    controller.add(item);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${item.name} added')));
  }

  void _openDetail(BuildContext context, PantryItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(controller: controller, itemId: item.id),
      ),
    );
  }

  void _openLegal(BuildContext context, String which) {
    final page = which == 'terms'
        ? const LegalScreen(title: 'Terms of Use', sections: termsSections)
        : const LegalScreen(title: 'Privacy Policy', sections: privacySections);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final today = DateTime.now();
        final items = controller.sortedItems(today);
        return Scaffold(
          appBar: AppBar(
            title: Text('PocketPantry (${items.length})'),
            actions: [
              PopupMenuButton<String>(
                tooltip: 'More',
                onSelected: (value) => _openLegal(context, value),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'terms', child: Text('Terms of Use')),
                  PopupMenuItem(
                    value: 'privacy',
                    child: Text('Privacy Policy'),
                  ),
                ],
              ),
            ],
          ),
          body: items.isEmpty
              ? _EmptyState(onAdd: () => _openAdd(context))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    _Summary(items: items, today: today),
                    for (final item in items)
                      _ItemTile(
                        item: item,
                        today: today,
                        onTap: () => _openDetail(context, item),
                      ),
                  ],
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAdd(context),
            icon: const Icon(Icons.add),
            label: const Text('Add item'),
          ),
        );
      },
    );
  }
}

/// Three counters (Expired / Soon / OK), like the overview in apps such as
/// NoWaste or Fridgely, so the user sees at a glance what needs attention.
class _Summary extends StatelessWidget {
  final List<PantryItem> items;
  final DateTime today;
  const _Summary({required this.items, required this.today});

  @override
  Widget build(BuildContext context) {
    int countOf(ItemStatus s) =>
        items.where((i) => statusFor(daysLeft(i.expiry, today)) == s).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          for (final s in ItemStatus.values) ...[
            Expanded(
              child: _SummaryCard(status: s, count: countOf(s)),
            ),
            if (s != ItemStatus.ok) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final ItemStatus status;
  final int count;
  const _SummaryCard({required this.status, required this.count});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(statusIcon(status), color: color),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(statusLabel(status), style: TextStyle(color: color)),
        ],
      ),
    );
  }
}

/// One row: name, status label, days text and price.
class _ItemTile extends StatelessWidget {
  final PantryItem item;
  final DateTime today;
  final VoidCallback onTap;
  const _ItemTile({
    required this.item,
    required this.today,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final days = daysLeft(item.expiry, today);
    final status = statusFor(days);
    final color = statusColor(status);
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(statusIcon(status), color: color),
        ),
        title: Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('${daysText(days)} · ${formatPrice(item.price)}'),
        trailing: StatusBadge(status),
      ),
    );
  }
}

/// Shown when there are no items: a clear message and a way forward.
class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.kitchen_outlined, size: 72, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Your pantry is empty',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Add the food you buy and PocketPantry will tell you what to use first.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add your first item'),
            ),
          ],
        ),
      ),
    );
  }
}
