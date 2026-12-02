import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/pantry_item.dart';
import '../pantry_controller.dart';
import '../rules.dart';
import '../theme.dart';
import '../widgets/product_image.dart';
import 'detail_screen.dart';
import 'form_screen.dart';
import 'legal_screen.dart';

/// Home screen (inventory): title with the number of items, search with
/// filters, category chips, status overview and the sorted product list.
class ListScreen extends StatefulWidget {
  final PantryController controller;
  const ListScreen({super.key, required this.controller});

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  String _query = ''; // text typed in the search bar
  ItemStatus? _status; // null = all statuses
  FoodCategory? _category; // null = all categories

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

  /// Bottom sheet with the filters. Changes are applied when the user taps
  /// "Show results"; closing the sheet keeps the old filters.
  Future<void> _openFilters() async {
    var status = _status;
    var category = _category;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: cream,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SectionLabel('Status'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip('All', null, status == null, () {
                      setSheet(() => status = null);
                    }),
                    for (final s in ItemStatus.values)
                      _chip(
                        statusLabel(s),
                        Icon(statusIcon(s), size: 18, color: statusColor(s)),
                        status == s,
                        () => setSheet(() => status = s),
                      ),
                  ],
                ),
                const SectionLabel('Category'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip('All', null, category == null, () {
                      setSheet(() => category = null);
                    }),
                    for (final c in FoodCategory.values)
                      _chip(
                        c.label,
                        Icon(c.icon, size: 18, color: c.color),
                        category == c,
                        () => setSheet(() => category = c),
                      ),
                  ],
                ),
                const SectionLabel('Sort order'),
                const Row(
                  children: [
                    Icon(Icons.sort_rounded, color: brandGreen),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'By expiry date: fewest days left first, '
                        'then A–Z by name.',
                        style: TextStyle(color: muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setSheet(() {
                          status = null;
                          category = null;
                        }),
                        style: OutlinedButton.styleFrom(foregroundColor: ink),
                        child: const Text('Reset'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Show results'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (apply == true) {
      setState(() {
        _status = status;
        _category = category;
      });
    }
  }

  Widget _chip(String label, Widget? icon, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      avatar: icon,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: brandGreenLight,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? brandGreen : line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) => onTap(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final today = DateTime.now();
        // Rule B order. Search and filters only hide rows; they never change
        // the order.
        final all = controller.sortedItems(today);
        final shown = all.where((item) {
          final text = item.name.toLowerCase().contains(_query.toLowerCase());
          final st =
              _status == null ||
              statusFor(daysLeft(item.expiry, today)) == _status;
          final cat = _category == null || item.category == _category;
          return text && st && cat;
        }).toList();
        final needAttention = all
            .where((i) => daysLeft(i.expiry, today) <= soonThresholdDays)
            .length;
        // Category chips: only the categories the user actually has.
        final usedCategories = FoodCategory.values
            .where((c) => all.any((i) => i.category == c))
            .toList();

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 110),
              children: [
                _topBar(),
                _title(all.length, needAttention),
                if (all.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: _EmptyState(onAdd: _openAdd),
                  )
                else ...[
                  _searchBar(),
                  if (usedCategories.length > 1) _categoryChips(usedCategories),
                  _overview(all, today),
                  _listHeader(shown.length),
                  if (shown.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No items match your search or filters',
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
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _openAdd,
            tooltip: 'Add item',
            elevation: 3,
            backgroundColor: const Color(0xFFD3E8D9),
            foregroundColor: brandGreen,
            child: const Icon(Icons.add_rounded, size: 32),
          ),
        );
      },
    );
  }

  /// Logo on its own, with the menu (Terms / Privacy) on the right.
  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 4, 0),
      child: Row(
        children: [
          const PantryLogo(size: 40),
          const Spacer(),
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

  /// Exam requirement: the title shows the number of items, e.g.
  /// "PocketPantry (6)".
  Widget _title(int count, int needAttention) {
    final subtitle = count == 0
        ? 'Track your food, waste less'
        : needAttention == 0
        ? 'Everything is fresh'
        : '$needAttention ${needAttention == 1 ? 'item needs' : 'items need'} attention';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PocketPantry ($count)',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: muted, fontSize: 15)),
        ],
      ),
    );
  }

  Widget _searchBar() {
    final active = _status != null || _category != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        onChanged: (v) => setState(() => _query = v.trim()),
        decoration: InputDecoration(
          hintText: 'Search your pantry',
          prefixIcon: const Icon(Icons.search_rounded, color: muted),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              tooltip: 'Filters',
              onPressed: _openFilters,
              style: IconButton.styleFrom(
                backgroundColor: active ? brandGreen : brandGreenLight,
              ),
              icon: Icon(
                Icons.tune_rounded,
                color: active ? Colors.white : brandGreen,
              ),
            ),
          ),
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

  Widget _categoryChips(List<FoodCategory> used) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        children: [
          _chip('All', null, _category == null, () {
            setState(() => _category = null);
          }),
          for (final c in used) ...[
            const SizedBox(width: 8),
            _chip(
              c.label,
              Icon(c.icon, size: 18, color: c.color),
              _category == c,
              () => setState(() => _category = _category == c ? null : c),
            ),
          ],
        ],
      ),
    );
  }

  /// Three tiles with the number of Expired / Soon / OK items. Tapping a
  /// tile shows only that status; tapping it again shows everything.
  Widget _overview(List<PantryItem> items, DateTime today) {
    int countOf(ItemStatus s) =>
        items.where((i) => statusFor(daysLeft(i.expiry, today)) == s).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          for (final s in ItemStatus.values) ...[
            Expanded(
              child: _StatusTile(
                status: s,
                count: countOf(s),
                selected: _status == s,
                onTap: () => setState(() => _status = _status == s ? null : s),
              ),
            ),
            if (s != ItemStatus.ok) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Widget _listHeader(int shown) {
    final filtered = _status != null || _category != null || _query.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              filtered ? 'Results ($shown)' : 'All items',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
          ),
          if (_status != null || _category != null)
            TextButton(
              onPressed: () => setState(() {
                _status = null;
                _category = null;
              }),
              child: const Text('Clear filters'),
            )
          else
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  Icon(Icons.sort_rounded, size: 16, color: muted),
                  SizedBox(width: 4),
                  Text(
                    'By expiry date',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                ],
              ),
            ),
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
      color: selected ? color.withValues(alpha: 0.12) : Colors.white,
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
          child: Row(
            children: [
              Icon(statusIcon(status), color: color, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: ink,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      statusLabel(status),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One product: picture (photo or category icon), name, days text, price
/// (my extra field) and the status badge.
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
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: line),
            ),
            child: Row(
              children: [
                ProductImage(
                  category: item.category,
                  photoPath: item.photoPath,
                  size: 54,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Line 1: name and status badge.
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Line 2 (full width): days text and price.
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded, size: 14, color: color),
                          const SizedBox(width: 4),
                          // One line that shrinks with "…" on narrow
                          // phones: days text, then my extra field (price).
                          Flexible(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: daysText(days),
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '  ·  ${formatPrice(item.price)}',
                                    style: const TextStyle(color: muted),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          SizedBox(
            width: 180,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 130,
                  height: 130,
                  decoration: const BoxDecoration(
                    color: brandGreenLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shopping_basket_outlined,
                    size: 58,
                    color: brandGreen,
                  ),
                ),
                for (final (c, a) in const [
                  (FoodCategory.fruits, Alignment(-1, -0.7)),
                  (FoodCategory.dairy, Alignment(1, -0.3)),
                  (FoodCategory.bakery, Alignment(-0.7, 1)),
                ])
                  Align(
                    alignment: a,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: IconBubble(c.icon, c.color, size: 42),
                    ),
                  ),
              ],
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
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add your first item'),
            style: FilledButton.styleFrom(minimumSize: const Size(230, 52)),
          ),
        ],
      ),
    );
  }
}
