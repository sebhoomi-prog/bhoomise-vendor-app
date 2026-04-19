import 'dart:convert';
import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/vendor_store_service.dart';
import '../../navigation/presentation/controllers/partner_shell_controller.dart';

Map<String, dynamic> _firestoreOrderToHarvestCard(
  String id,
  Map<String, dynamic> m,
) {
  final st = m['status'] as String? ?? '';
  final statusU = st.toUpperCase();
  return {
    'firestoreId': id,
    'id': id.length > 8 ? id.substring(id.length - 8) : id,
    'customer': m['storeName'] as String? ?? 'Supply order',
    'item': '${m['type'] ?? 'supply'} · $st',
    'price': m['totalLabel'] as String? ?? '—',
    'badge': {
      'kind': st == 'in_transit' ? 'muted' : 'new',
      'label': statusU.isEmpty ? 'NEW' : statusU,
    },
  };
}

/// Vendor **Incoming Harvest Requests** — Figma Orders tab (editorial hero, featured order, filters, list, FAB).
///
/// Legacy B2B list remains [SupplyOrdersPage] at [AppRoutes.adminSupplyOrders].
class VendorHarvestRequestsPage extends StatefulWidget {
  const VendorHarvestRequestsPage({super.key});

  @override
  State<VendorHarvestRequestsPage> createState() =>
      _VendorHarvestRequestsPageState();
}

class _VendorHarvestRequestsPageState extends State<VendorHarvestRequestsPage> {
  String _filterId = 'newest';

  Future<Map<String, dynamic>> _load() async {
    final raw = await rootBundle.loadString(
      'assets/mock_api/store/harvest_requests.json',
    );
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return m['data'] as Map<String, dynamic>? ?? {};
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    const headerH = 72.0;
    final bodyTop = topInset + headerH + 24;
    final fabBottom = 96 + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: DesignTokens.figmaHeaderFrostTint,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data!;
          final stream = Get.isRegistered<VendorStoreService>()
              ? Get.find<VendorStoreService>().watchOrders()
              : null;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, ordSnap) {
              final mockOrders = (d['orders'] as List<dynamic>? ?? [])
                  .map((e) => e as Map<String, dynamic>)
                  .toList();
              final fsOrders = <Map<String, dynamic>>[];
              if (ordSnap.hasData) {
                for (final doc in ordSnap.data!.docs) {
                  fsOrders.add(_firestoreOrderToHarvestCard(doc.id, doc.data()));
                }
              }
              final ordersOut =
                  fsOrders.isNotEmpty ? fsOrders : mockOrders;
              final queueSize = fsOrders.isNotEmpty
                  ? fsOrders.length
                  : (d['queue_size'] as num?)?.toInt() ?? 0;

              return Stack(
            clipBehavior: Clip.none,
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      bodyTop,
                      24,
                      fabBottom + 72,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (d['eyebrow'] as String? ?? '').toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              height: 16 / 12,
                              letterSpacing: 2.4,
                              color: DesignTokens.figmaStoreMeta,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _Headline48(data: d),
                          const SizedBox(height: 16),
                          Text(
                            d['description'] as String? ?? '',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              height: 29 / 18,
                              color: const Color(0xFF3E4A3D),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _QuickStatsRow(
                            queue: queueSize,
                            priority:
                                (d['priority_count'] as num?)?.toInt() ?? 0,
                          ),
                          const SizedBox(height: 48),
                          _FeaturedOrderCard(featured: d['featured'] as Map<String, dynamic>? ?? {}),
                          const SizedBox(height: 48),
                          _FungalFiltersBlock(
                            title: d['filter_title'] as String? ?? 'Fungal Filters',
                            filters: (d['filters'] as List<dynamic>? ?? [])
                                .map((e) => e as Map<String, dynamic>)
                                .toList(),
                            selectedId: _filterId,
                            onSelect: (id) => setState(() => _filterId = id),
                          ),
                          const SizedBox(height: 24),
                          _InventoryAlertCard(
                            alert: d['inventory_alert'] as Map<String, dynamic>? ?? {},
                          ),
                          const SizedBox(height: 32),
                          ...ordersOut.map(
                                (o) => Padding(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  child: _CompactOrderCard(
                                    order: o,
                                    firestoreOrderId:
                                        o['firestoreId'] as String?,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _HarvestTopBar(
                  height: headerH,
                  topPadding: topInset,
                  showBack: Navigator.of(context).canPop(),
                  onBack: () => Navigator.of(context).maybePop(),
                  onProfile: () {
                    if (Get.isRegistered<PartnerShellController>()) {
                      Get.find<PartnerShellController>().setTab(3);
                    } else {
                      Get.offNamed(AppRoutes.partnerShell, arguments: 3);
                    }
                  },
                ),
              ),
              Positioned(
                right: 24,
                bottom: fabBottom,
                child: Material(
                  elevation: 8,
                  shadowColor: const Color(0xFF121C2A).withValues(alpha: 0.15),
                  color: DesignTokens.figmaHeroCtaGreenAlt,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () =>
                        Get.toNamed(AppRoutes.vendorAddCultivation),
                    child: const SizedBox(
                      width: 64,
                      height: 64,
                      child: Icon(Icons.add, color: Colors.white, size: 28),
                    ),
                  ),
                ),
              ),
            ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Headline48 extends StatelessWidget {
  const _Headline48({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final parts = data['title_parts'] as Map<String, dynamic>? ?? {};
    final before = parts['before'] as String? ?? 'Incoming ';
    final accent = parts['accent'] as String? ?? 'Harvest';
    final after = parts['after'] as String? ?? ' Requests';
    return FittedBox(
      alignment: Alignment.centerLeft,
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          style: GoogleFonts.manrope(
            fontSize: 48,
            fontWeight: FontWeight.w800,
            height: 1,
            letterSpacing: -2.4,
            color: DesignTokens.figmaSectionInk,
          ),
          children: [
            TextSpan(text: before),
            TextSpan(
              text: accent,
              style: GoogleFonts.manrope(
                fontSize: 48,
                fontWeight: FontWeight.w800,
                height: 1,
                letterSpacing: -2.4,
                color: DesignTokens.figmaHeroCtaGreen,
              ),
            ),
            TextSpan(text: after),
          ],
        ),
      ),
    );
  }
}

class _QuickStatsRow extends StatelessWidget {
  const _QuickStatsRow({required this.queue, required this.priority});

  final int queue;
  final int priority;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
            decoration: BoxDecoration(
              color: DesignTokens.figmaCategoryCard,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'QUEUE SIZE',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 15 / 10,
                    letterSpacing: 1,
                    color: const Color(0xFF555F6F),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$queue',
                  style: GoogleFonts.inter(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    height: 36 / 30,
                    color: DesignTokens.figmaSectionInk,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
            decoration: BoxDecoration(
              color: DesignTokens.figmaHeroCtaGreen.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: DesignTokens.figmaHeroCtaGreen.withValues(alpha: 0.1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PRIORITY',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 15 / 10,
                    letterSpacing: 1,
                    color: DesignTokens.figmaHeroCtaGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  priority.toString().padLeft(2, '0'),
                  style: GoogleFonts.inter(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    height: 36 / 30,
                    color: DesignTokens.figmaHeroCtaGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HarvestTopBar extends StatelessWidget {
  const _HarvestTopBar({
    required this.height,
    required this.topPadding,
    required this.showBack,
    required this.onBack,
    required this.onProfile,
  });

  final double height;
  final double topPadding;
  final bool showBack;
  final VoidCallback onBack;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FF).withValues(alpha: 0.7),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              top: topPadding,
              left: showBack ? 4 : 8,
              right: 24,
              bottom: 16,
            ),
            child: SizedBox(
              height: height - 16,
              child: Row(
                children: [
                  if (showBack)
                    IconButton(
                      onPressed: onBack,
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: DesignTokens.figmaHeroCtaGreen,
                        size: 20,
                      ),
                    ),
                  Icon(
                    Icons.eco_rounded,
                    color: DesignTokens.figmaHeroCtaGreen,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  const Spacer(),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onProfile,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFDEE9FC),
                          boxShadow: [
                            BoxShadow(
                              color: DesignTokens.figmaHeroCtaGreen
                                  .withValues(alpha: 0.1),
                              spreadRadius: 2,
                            ),
                          ],
                          image: const DecorationImage(
                            image: NetworkImage(
                              'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?fm=jpg&fit=crop&w=200&q=80',
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturedOrderCard extends StatelessWidget {
  const _FeaturedOrderCard({required this.featured});

  final Map<String, dynamic> featured;

  @override
  Widget build(BuildContext context) {
    final lines = (featured['lines'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final url = featured['image_url'] as String? ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 340 / 256,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: DesignTokens.figmaCategoryCard,
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: DesignTokens.figmaHeroCtaGreen,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Text(
                      (featured['priority_badge'] as String? ?? '')
                          .toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ID #${featured['order_id'] ?? ''}',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                              color: DesignTokens.figmaStoreMeta,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            featured['customer'] as String? ?? '',
                            style: GoogleFonts.manrope(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              height: 32 / 24,
                              color: DesignTokens.figmaSectionInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      featured['price'] as String? ?? '',
                      style: GoogleFonts.inter(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        height: 32 / 24,
                        color: DesignTokens.figmaSectionInk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                ...lines.map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: DesignTokens.figmaCategoryCard,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.spa_rounded,
                            size: 16,
                            color: DesignTokens.figmaHeroCtaGreen,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              line,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                height: 20 / 14,
                                color: DesignTokens.figmaSectionInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9999),
                          gradient: const LinearGradient(
                            colors: [
                              DesignTokens.figmaHeroCtaGreen,
                              DesignTokens.figmaHeroCtaGreenAlt,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Get.snackbar(
                              'Order',
                              'Accept — will connect to fulfillment API.',
                              snackPosition: SnackPosition.BOTTOM,
                            ),
                            borderRadius: BorderRadius.circular(9999),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: Text(
                                  'Accept Order',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: () => Get.snackbar(
                          'Order',
                          'Rejected — draft message to customer.',
                          snackPosition: SnackPosition.BOTTOM,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF3E4A3D),
                          side: BorderSide(
                            color: const Color(0x4DBDCABA),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9999),
                          ),
                        ),
                        child: Text(
                          'Reject',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FungalFiltersBlock extends StatelessWidget {
  const _FungalFiltersBlock({
    required this.title,
    required this.filters,
    required this.selectedId,
    required this.onSelect,
  });

  final String title;
  final List<Map<String, dynamic>> filters;
  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: DesignTokens.figmaCategoryCard,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.filter_list_rounded,
                  color: DesignTokens.figmaHeroCtaGreen, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 28 / 18,
                  color: DesignTokens.figmaSectionInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: filters.map((f) {
              final id = f['id'] as String? ?? '';
              final label = f['label'] as String? ?? '';
              final sel = selectedId == id;
              return Material(
                color: sel
                    ? DesignTokens.figmaHeroCtaGreen
                    : const Color(0xFFD9E3F6),
                borderRadius: BorderRadius.circular(9999),
                child: InkWell(
                  onTap: () => onSelect(id),
                  borderRadius: BorderRadius.circular(9999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 16 / 12,
                        color: sel ? Colors.white : const Color(0xFF555F6F),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _InventoryAlertCard extends StatelessWidget {
  const _InventoryAlertCard({required this.alert});

  final Map<String, dynamic> alert;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: DesignTokens.figmaSectionInk,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -64,
            bottom: -64,
            child: Opacity(
              opacity: 0.1,
              child: Container(
                width: 136,
                height: 136,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (alert['eyebrow'] as String? ?? '').toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 15 / 10,
                  letterSpacing: 1,
                  color: DesignTokens.figmaAccentLime,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                alert['body'] as String? ?? '',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 28 / 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => Get.offNamed(
                  AppRoutes.partnerShell,
                  arguments: 1,
                ),
                icon: Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: const Color(0xFF62DF7D),
                ),
                label: Text(
                  '${alert['cta'] ?? 'Update Catalog'} →',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF62DF7D),
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: const Color(0xFF62DF7D),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactOrderCard extends StatelessWidget {
  const _CompactOrderCard({
    required this.order,
    this.firestoreOrderId,
  });

  final Map<String, dynamic> order;
  /// When set, Accept / Reject update Firestore order status.
  final String? firestoreOrderId;

  @override
  Widget build(BuildContext context) {
    final badge = order['badge'] as Map<String, dynamic>? ?? {};
    final kind = badge['kind'] as String? ?? 'new';
    final label = badge['label'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ID #${order['id'] ?? ''}',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: DesignTokens.figmaStoreMeta,
                ),
              ),
              if (kind == 'new')
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: DesignTokens.figmaHeroCtaGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: DesignTokens.figmaHeroCtaGreen,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DesignTokens.figmaStoreMeta,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order['customer'] as String? ?? '',
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 28 / 20,
              color: DesignTokens.figmaSectionInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            order['item'] as String? ?? '',
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 20 / 14,
              color: const Color(0xFF3E4A3D),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                order['price'] as String? ?? '',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  height: 28 / 18,
                  color: DesignTokens.figmaSectionInk,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  height: 2,
                  color: DesignTokens.figmaCategoryCard,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9999),
                    gradient: const LinearGradient(
                      colors: [
                        DesignTokens.figmaHeroCtaGreen,
                        DesignTokens.figmaHeroCtaGreenAlt,
                      ],
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: firestoreOrderId == null
                          ? null
                          : () async {
                              FocusManager.instance.primaryFocus?.unfocus();
                              try {
                                await Get.find<VendorStoreService>()
                                    .updateOrderStatus(
                                      firestoreOrderId!,
                                      'confirmed',
                                    );
                                Get.snackbar(
                                  'Updated',
                                  'Order marked confirmed.',
                                );
                              } on Object catch (e) {
                                Get.snackbar('Could not update', '$e');
                              }
                            },
                      borderRadius: BorderRadius.circular(9999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: Text(
                            'Accept',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: firestoreOrderId == null
                    ? null
                    : () async {
                        FocusManager.instance.primaryFocus?.unfocus();
                        try {
                          await Get.find<VendorStoreService>().updateOrderStatus(
                            firestoreOrderId!,
                            'cancelled',
                          );
                          Get.snackbar(
                            'Updated',
                            'Order marked cancelled.',
                          );
                        } on Object catch (e) {
                          Get.snackbar('Could not update', '$e');
                        }
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF3E4A3D),
                  side: const BorderSide(color: Color(0x4DBDCABA)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
                child: Text(
                  'Reject',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
