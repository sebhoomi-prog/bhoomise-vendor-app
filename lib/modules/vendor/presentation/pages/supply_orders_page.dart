import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/admin_surface.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/admin_hub_app_bar.dart';

/// Admin **Orders** tab — B2B list + filters (mock JSON).
class SupplyOrdersPage extends StatefulWidget {
  const SupplyOrdersPage({super.key});

  @override
  State<SupplyOrdersPage> createState() => _SupplyOrdersPageState();
}

class _SupplyOrdersPageState extends State<SupplyOrdersPage> {
  final _search = TextEditingController();
  _OrderFilter _filter = _OrderFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final raw = await rootBundle.loadString(
      'assets/mock_api/admin/supply_orders.json',
    );
    final m = jsonDecode(raw) as Map<String, dynamic>;
    final data = m['data'] as Map<String, dynamic>? ?? {};
    return (data['orders'] as List<dynamic>? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  bool _matchesFilter(String? status) {
    switch (_filter) {
      case _OrderFilter.all:
        return true;
      case _OrderFilter.active:
        return status == 'in_transit' || status == 'confirmed';
      case _OrderFilter.transit:
        return status == 'in_transit';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminSurface.background,
      appBar: const AdminHubAppBar(title: 'Orders', modeBadgeText: 'STORE'),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          var orders = snap.data!;
          final q = _search.text.trim().toLowerCase();
          if (q.isNotEmpty) {
            orders = orders
                .where(
                  (o) =>
                      '${o['id']}'.toLowerCase().contains(q) ||
                      '${o['store_name']}'.toLowerCase().contains(q),
                )
                .toList();
          }
          orders = orders
              .where((o) => _matchesFilter(o['status'] as String?))
              .toList();

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FULFILLMENT',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: AdminSurface.eyebrow,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Incoming orders',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AdminSurface.headline,
                              letterSpacing: -0.6,
                            ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search order ID or store…',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              DesignTokens.radiusXl,
                            ),
                            borderSide: const BorderSide(
                              color: AdminSurface.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              DesignTokens.radiusXl,
                            ),
                            borderSide: const BorderSide(
                              color: AdminSurface.border,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FilterChip(
                            label: 'All',
                            selected: _filter == _OrderFilter.all,
                            onTap: () =>
                                setState(() => _filter = _OrderFilter.all),
                          ),
                          _FilterChip(
                            label: 'Active',
                            selected: _filter == _OrderFilter.active,
                            onTap: () =>
                                setState(() => _filter = _OrderFilter.active),
                          ),
                          _FilterChip(
                            label: 'In transit',
                            selected: _filter == _OrderFilter.transit,
                            onTap: () =>
                                setState(() => _filter = _OrderFilter.transit),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (orders.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    32,
                    20,
                    88 + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: Text(
                        'No orders match this view.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AdminSurface.headline.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: AdminSurface.pagePaddingList(context),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, i) {
                      final o = orders[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _OrderCard(order: o),
                      );
                    }, childCount: orders.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

enum _OrderFilter { all, active, transit }

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AdminSurface.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: selected ? Colors.white : AdminSurface.headline,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Map<String, dynamic> order;

  (String, Color, Color) _statusStyle(String? s) {
    switch (s) {
      case 'in_transit':
        return ('IN TRANSIT', const Color(0xFF1E3A5F), const Color(0xFFDBEAFE));
      case 'confirmed':
        return ('CONFIRMED', const Color(0xFF065F46), const Color(0xFFD1FAE5));
      default:
        final raw = (s ?? '').trim();
        return (
          raw.isEmpty ? 'STATUS' : raw.toUpperCase(),
          AdminSurface.headline,
          AdminSurface.networkCard,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = order['status'] as String?;
    final (label, fg, bg) = _statusStyle(st);
    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DesignTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order['id'] as String? ?? '',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AdminSurface.headline,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.storefront_rounded,
                  size: 18,
                  color: AdminSurface.headline.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order['store_name'] as String? ?? '',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AdminSurface.headline.withValues(alpha: 0.75),
                    ),
                  ),
                ),
                Text(
                  order['total_label'] as String? ?? '',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AdminSurface.darkCard,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
