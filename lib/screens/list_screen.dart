import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../pantry_controller.dart';
import '../rules.dart';
import '../theme.dart';
import 'detail_screen.dart';
import 'form_screen.dart';
import 'legal_screen.dart';

/// Home screen: logo + count, search, status overview and the sorted list.
class ListScreen extends StatefulWidget {
  final PantryController controller;
  const ListScreen({super.key, required this.controller});

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  String _query = ''; // text typed in the search bar
  ItemStatus? _filter; // null = show all statuses

  PantryController get controller => widget.controller;

  Future<void> _openAdd() async {
    final item = await Navigator.push<PantryItem>(
      context,
      MaterialPageRoute(builder: (_) => FormScreen()),
    );
    if (item == null || !mounted) return;
    await controller.add(item);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${item.name} added')));
  }

  void _openDetail(PantryItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(controller: controller, itemId: item.id),
      ),
    );
  }

  void _openLegal(String which) {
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
        // Rule B order. Search and the status filter only hide rows; they
        // never change the order.
        final all = controller.sortedItems(today);
        final shown = all.where((item) {
          final matchesText = item.name.toLowerCase().contains(
            _query.toLowerCase(),
          );
          final matchesStatus =
              _filter == null ||
              statusFor(daysLeft(item.expiry, today)) == _filter;
          return matchesText && matchesStatus;
        }).toList();
        final needAttention = all
            .where((i) => daysLeft(i.expiry, today) <= soonThresholdDays)
            .length;

        return Scaffold(
          body: SafeArea(
            child: all.isEmpty
                ? Column(
                    children: [
                      _header(all.length, needAttention),
                      Expanded(child: _EmptyState(onAdd: _openAdd)),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 110),
                    children: [
                      _header(all.length, needAttention),
                      _searchBar(),
                      _overview(all, today),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                        child: Row(
                          children: [
                            Text(
                              _filter == null
                                  ? 'All items'
                                  : '${statusLabel(_filter!)} items',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.sort_rounded,
                              size: 16,
                              color: muted,
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'By expiry date',
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      if (shown.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              'No items match your search',
                              style: TextStyle(color: muted),
                            ),
                          ),
                        ),
                      for (final item in shown)
                        _ItemCard(
                          item: item,
                          today: today,
                          onTap: () => _openDetail(item),
                        ),
                    ],
                  ),
          ),
          floatingActionButton: FloatingActionButton.large(
            onPressed: _openAdd,
            tooltip: 'Add item',
            child: const Icon(Icons.add_rounded, size: 36),
          ),
        );
      },
    );
  }

  /// Logo, app name with the number of items, and a small subtitle.
  Widget _header(int count, int needAttention) {
    final subtitle = count == 0
        ? 'Track your food, waste less'
        : needAttention == 0
        ? 'Everything is fresh'
        : '$needAttention ${needAttention == 1 ? 'item needs' : 'items need'} attention';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
      child: Row(
        children: [
          const PantryLogo(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Exam requirement: the title shows the number of items.
                Text(
                  'PocketPantry ($count)',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                Text(subtitle, style: const TextStyle(color: muted)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            icon: const Icon(Icons.more_vert_rounded, color: ink),
            onSelected: _openLegal,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'terms', child: Text('Terms of Use')),
              PopupMenuItem(value: 'privacy', child: Text('Privacy Policy')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TextField(
        onChanged: (v) => setState(() => _query = v.trim()),
        decoration: InputDecoration(
          hintText: 'Search your pantry',
          prefixIcon: const Icon(Icons.search_rounded, color: muted),
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: line),
          ),
        ),
      ),
    );
  }

  /// Three tiles with the number of Expired / Soon / OK items. Tapping a
  /// tile shows only that status; tapping it again shows everything.
  Widget _overview(List<PantryItem> items, DateTime today) {
    int countOf(ItemStatus s) =>
        items.where((i) => statusFor(daysLeft(i.expiry, today)) == s).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          for (final s in ItemStatus.values) ...[
            Expanded(
              child: _StatusTile(
                status: s,
                count: countOf(s),
                selected: _filter == s,
                onTap: () => setState(() => _filter = _filter == s ? null : s),
              ),
            ),
            if (s != ItemStatus.ok) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final ItemStatus status;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  const _StatusTile({
    required this.status,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Material(
      color: selected ? color.withValues(alpha: 0.14) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? color : line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(statusIcon(status), color: color, size: 18),
                  ),
                  const Spacer(),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                statusLabel(status),
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One product: coloured accent bar, name, days text, price, status badge.
class _ItemCard extends StatelessWidget {
  final PantryItem item;
  final DateTime today;
  final VoidCallback onTap;
  const _ItemCard({
    required this.item,
    required this.today,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final days = daysLeft(item.expiry, today);
    final status = statusFor(days);
    final color = statusColor(status);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 14, 10, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Row(
              children: [
                // Accent bar in the status colour.
                Container(
                  width: 5,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.event_rounded, size: 14, color: color),
                          const SizedBox(width: 4),
                          Text(
                            daysText(days),
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text('  ·  ', style: TextStyle(color: muted)),
                          // Rule C: my extra field (price).
                          Text(
                            formatPrice(item.price),
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                StatusBadge(status),
                const Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
          ),
        ),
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
            Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                color: brandGreenLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_basket_outlined,
                size: 52,
                color: brandGreen,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Your pantry is empty',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add the food you buy and PocketPantry will show you what to use first.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, height: 1.4),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add your first item'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(220, 50),
                foregroundColor: brandGreen,
                side: const BorderSide(color: brandGreen),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
