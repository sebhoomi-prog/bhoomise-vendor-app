import 'dart:convert';
import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/utils/money.dart';
import '../../data/vendor_store_service.dart';
import '../../navigation/presentation/controllers/partner_shell_controller.dart';

const _kMuted = Color(0xFF71717A);
const _kInk = Color(0xFF121C2A);
const _kBody = Color(0xFF3E4A3D);

String _packLabel(int? grams) {
  if (grams == null || grams <= 0) return '';
  if (grams % 1000 == 0 && grams >= 1000) {
    final kg = grams ~/ 1000;
    return '$kg kg Pack';
  }
  return '$grams g Pack';
}

String _shortBlurb(String? raw, {int max = 52}) {
  final t = (raw ?? '').trim();
  if (t.isEmpty) return 'Premium mushrooms for your kitchen.';
  if (t.length <= max) return t;
  return '${t.substring(0, max)}…';
}

double _freshnessFromStock(int stock, String id) {
  final h = id.hashCode.abs() % 17;
  final base = (stock.clamp(0, 80) / 100.0 * 0.35) + 0.45 + h * 0.004;
  return base.clamp(0.55, 0.98);
}

Map<String, dynamic> _submissionDocToCardItem(
  String docId,
  Map<String, dynamic> data,
) {
  final status = data['approvalStatus'] as String? ?? 'pending';
  final stock = (data['stock'] as num?)?.toInt() ?? 0;
  final priceMinor = (data['priceMinor'] as num?)?.toInt() ?? 0;
  final grams = (data['packTotalGrams'] as num?)?.toInt();
  final title = data['title'] as String? ?? 'Listing';
  final desc = data['description'] as String?;

  late String badge;
  late String stockTone;
  switch (status) {
    case 'approved':
      badge = 'IN STOCK';
      stockTone = stock <= 5 ? 'red' : 'green';
      break;
    case 'rejected':
      badge = 'REJECTED';
      stockTone = 'red';
      break;
    default:
      badge = 'PENDING REVIEW';
      stockTone = 'grey';
  }

  final pct = stock.clamp(0, 120);
  final tags = <String>['all'];
  if (stock > 0 && stock <= 8 && status == 'approved') tags.add('low');
  if (stock <= 0) tags.add('seasonal');

  return {
    'firestore_doc_id': docId,
    'name': title,
    'tagline': _shortBlurb(desc),
    'price': formatInrMinor(priceMinor),
    'priceMinor': priceMinor,
    'batch': docId.length > 6 ? docId.substring(docId.length - 6) : docId,
    'listing_status': status,
    'stock_tone': stockTone,
    'stock_pct': pct,
    'stock_count': stock,
    'badge': badge,
    'image_url': '',
    'pack_label': _packLabel(grams),
    'filter_tags': tags,
    'action_label': status == 'pending' ? 'Edit' : 'View',
    'freshness': _freshnessFromStock(stock, docId),
    'hero_badge': status == 'approved' ? 'PREMIUM SELECTION' : badge,
  };
}

Map<String, dynamic> _enrichMockItem(Map<String, dynamic> raw) {
  final m = Map<String, dynamic>.from(raw);
  final pct = (m['stock_pct'] as num?)?.toInt() ?? 0;
  final tags = <String>['all'];
  if (pct > 0 && pct <= 22) tags.add('low');
  if (pct <= 0) tags.add('seasonal');
  m['filter_tags'] = tags;
  m['tagline'] ??= _shortBlurb(
    'Great for steak & healthy substitute — chef loved.',
    max: 48,
  );
  m['pack_label'] ??= '${(pct % 4 + 1) * 100} g Pack';
  m['stock_count'] ??= (pct * 0.15).round() + 2;
  m['freshness'] ??= _freshnessFromStock(pct, m['name'] as String? ?? '');
  m['hero_badge'] ??= 'PREMIUM SELECTION';
  final priceStr = m['price'] as String? ?? '';
  if (priceStr.startsWith(r'$')) {
    final n = double.tryParse(priceStr.replaceAll(RegExp(r'[^\d.]'), ''));
    if (n != null) {
      m['price'] = formatInrMinor((n * 100).round());
    }
  }
  return m;
}

/// Vendor **My Products** — inventory grid (Firestore submissions + mock), filters, bento layout.
class VendorCuratedCollectionsPage extends StatefulWidget {
  const VendorCuratedCollectionsPage({super.key});

  @override
  State<VendorCuratedCollectionsPage> createState() =>
      _VendorCuratedCollectionsPageState();
}

class _VendorCuratedCollectionsPageState extends State<VendorCuratedCollectionsPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchCtrl = TextEditingController();
  String _filterId = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!Get.isRegistered<VendorStoreService>()) return;
      await Get.find<VendorStoreService>().ensurePartnerStoreContext();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadChrome() async {
    final raw = await rootBundle.loadString(
      'assets/mock_api/store/curated_collections.json',
    );
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return m['data'] as Map<String, dynamic>? ?? {};
  }

  bool _itemMatchesFilter(Map<String, dynamic> item, String filterId) {
    if (filterId == 'all') return true;
    final tags = (item['filter_tags'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    return tags.contains(filterId);
  }

  bool _matchesSearch(Map<String, dynamic> item, String q) {
    if (q.isEmpty) return true;
    final name = (item['name'] as String? ?? '').toLowerCase();
    final batch = (item['batch'] as String? ?? '').toLowerCase();
    return name.contains(q) || batch.contains(q);
  }

  void _onListingPrimaryTap(BuildContext context, Map<String, dynamic> item) {
    final id = item['firestore_doc_id'] as String?;
    final st = item['listing_status'] as String? ?? '';
    if (id == null || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sign in as a vendor with Firestore partner profile to load real listings.',
          ),
        ),
      );
      return;
    }
    if (st == 'pending') {
      Get.toNamed(AppRoutes.vendorAddCultivation, arguments: id);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          st == 'approved'
              ? 'This listing is live in the catalog. Update store inventory from Insights.'
              : 'Rejected listings cannot be edited. Submit a new listing.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    const headerH = 72.0;
    final bodyTop = topInset + headerH + 16;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FA),
      drawer: _VendorDrawer(onSelectTab: (stack) {
        Navigator.pop(context);
        if (Get.isRegistered<PartnerShellController>()) {
          Get.find<PartnerShellController>().setTab(stack);
        }
      }),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _loadChrome(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final chrome = snap.data!;
          final stream = Get.isRegistered<VendorStoreService>()
              ? Get.find<VendorStoreService>().watchListingSubmissions()
              : null;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, invSnap) {
              final fsItems = <Map<String, dynamic>>[];
              if (invSnap.hasData) {
                for (final doc in invSnap.data!.docs) {
                  fsItems.add(_submissionDocToCardItem(doc.id, doc.data()));
                }
              }
              final useLive = stream != null && invSnap.hasData;
              final mockRaw = (chrome['items'] as List<dynamic>? ?? [])
                  .map((e) => _enrichMockItem(Map<String, dynamic>.from(e as Map)))
                  .toList();
              final rawItems = useLive ? fsItems : mockRaw;
              final waitingFs = stream != null &&
                  !invSnap.hasData &&
                  invSnap.connectionState == ConnectionState.waiting;
              final q = _searchCtrl.text.trim().toLowerCase();
              final filtered = rawItems
                  .where((e) => _itemMatchesFilter(e, _filterId))
                  .where((e) => _matchesSearch(e, q))
                  .toList();

              final total = rawItems.length;
              final filters = <Map<String, String>>[
                {'id': 'all', 'label': 'All Stock ($total)'},
                {'id': 'low', 'label': 'Low Inventory'},
                {'id': 'seasonal', 'label': 'Seasonal Out'},
              ];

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
                          120 + MediaQuery.paddingOf(context).bottom,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'VENDOR DASHBOARD',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 1,
                                  color: DesignTokens.figmaHeroCtaGreen,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'My Products',
                                style: GoogleFonts.manrope(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                  letterSpacing: -1.2,
                                  color: _kInk,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final f in filters)
                                    _FilterPill(
                                      label: f['label']!,
                                      selected: _filterId == f['id'],
                                      onTap: () =>
                                          setState(() => _filterId = f['id']!),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              if (waitingFs)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 48),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              else if (filtered.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 48),
                                  child: Text(
                                    'No products match this filter.',
                                    style: GoogleFonts.inter(
                                      fontSize: 15,
                                      color: _kMuted,
                                    ),
                                  ),
                                )
                              else ...[
                                _FeaturedProductHero(
                                  item: filtered.first,
                                  onEdit: () =>
                                      _onListingPrimaryTap(context, filtered.first),
                                ),
                                const SizedBox(height: 32),
                                ..._buildSecondaryList(context, filtered.skip(1).toList()),
                                const SizedBox(height: 24),
                                _AddProductCta(
                                  onTap: () => Get.toNamed(
                                    AppRoutes.vendorAddCultivation,
                                  ),
                                ),
                              ],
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
                    child: _MyProductsTopBar(
                      height: headerH,
                      topPadding: topInset,
                      onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                      onProfile: () {
                        if (Get.isRegistered<PartnerShellController>()) {
                          Get.find<PartnerShellController>().setTab(3);
                        } else {
                          Get.offNamed(AppRoutes.partnerShell, arguments: 3);
                        }
                      },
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

  List<Widget> _buildSecondaryList(
    BuildContext context,
    List<Map<String, dynamic>> items,
  ) {
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final compact = item['stock_tone'] == 'red' ||
          ((item['filter_tags'] as List?)?.contains('low') ?? false);
      out.add(
        compact
            ? _CompactProductRow(
                item: item,
                onTap: () => _onListingPrimaryTap(context, item),
              )
            : _MediumProductCard(
                item: item,
                onTap: () => _onListingPrimaryTap(context, item),
              ),
      );
      if (i < items.length - 1) out.add(const SizedBox(height: 24));
    }
    return out;
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
      color: selected ? const Color(0xFF7FFC97) : const Color(0xFFEFF4FF),
      borderRadius: BorderRadius.circular(9999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? const Color(0xFF002109) : _kBody,
            ),
          ),
        ),
      ),
    );
  }
}

class _MyProductsTopBar extends StatelessWidget {
  const _MyProductsTopBar({
    required this.height,
    required this.topPadding,
    required this.onMenu,
    required this.onProfile,
  });

  final double height;
  final double topPadding;
  final VoidCallback onMenu;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              top: topPadding,
              left: 16,
              right: 24,
              bottom: 12,
            ),
            child: SizedBox(
              height: height - 12,
              child: Row(
                children: [
                  IconButton(
                    onPressed: onMenu,
                    icon: Icon(Icons.menu_rounded,
                        color: DesignTokens.figmaHeroCtaGreen, size: 26),
                  ),
                  Expanded(
                    child: Text(
                      'Marketplace',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 36 / 28,
                        letterSpacing: -0.75,
                        color: DesignTokens.figmaHeroCtaGreen,
                      ),
                    ),
                  ),
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onProfile,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DesignTokens.figmaHeroCtaGreenAlt
                              .withValues(alpha: 0.2),
                          width: 2,
                        ),
                        image: const DecorationImage(
                          image: NetworkImage(
                            'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?fm=jpg&fit=crop&w=200&q=80',
                          ),
                          fit: BoxFit.cover,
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

class _FeaturedProductHero extends StatelessWidget {
  const _FeaturedProductHero({
    required this.item,
    required this.onEdit,
  });

  final Map<String, dynamic> item;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final imageUrl = item['image_url'] as String? ?? '';
    final freshness = (item['freshness'] as num?)?.toDouble() ?? 0.82;
    final pack = item['pack_label'] as String? ?? '';
    final price = item['price'] as String? ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 400,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _ProductImage(url: imageUrl, fit: BoxFit.cover),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.6),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 24,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: DesignTokens.figmaHeroCtaGreenAlt,
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Text(
                                (item['hero_badge'] as String? ?? 'FEATURED')
                                    .toUpperCase(),
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                  color: const Color(0xFFF7FFF2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              item['name'] as String? ?? '',
                              style: GoogleFonts.manrope(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                height: 40 / 32,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item['tagline'] as String? ?? '',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                height: 20 / 14,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            pack,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                          Text(
                            price,
                            style: GoogleFonts.inter(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              height: 32 / 22,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HARVEST FRESHNESS',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          letterSpacing: -0.6,
                          color: _kBody,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9999),
                        child: SizedBox(
                          height: 8,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(
                                color: const Color(0xFFDEE9FC),
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: freshness.clamp(0.0, 1.0),
                                  child: ColoredBox(
                                    color: DesignTokens.figmaHeroCtaGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Harvested ${(freshness * 3).round()} days ago · score ${(freshness * 100).round()}%',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: DesignTokens.figmaHeroCtaGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kInk,
                    side: BorderSide(
                      color: const Color(0xFFBDCABA).withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                  child: Text(
                    'Edit Details',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                DecoratedBox(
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
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(9999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                        child: Text(
                          'Boost',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MediumProductCard extends StatelessWidget {
  const _MediumProductCard({
    required this.item,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = item['listing_status'] as String? ?? 'pending';
    final approved = status == 'approved' || status == 'live';
    final stockTone = item['stock_tone'] as String? ?? 'green';
    final badgeText = approved ? 'IN STOCK' : (item['badge'] as String? ?? '');
    final price = item['price'] as String? ?? '';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(32),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(48),
                child: SizedBox(
                  height: 160,
                  child: _ProductImage(
                    url: item['image_url'] as String? ?? '',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['name'] as String? ?? '',
                          style: GoogleFonts.manrope(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: _kInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['tagline'] as String? ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            height: 20 / 14,
                            color: _kMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9E3F6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      (item['pack_label'] as String? ?? 'Pack').toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.25,
                        color: _kBody,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 28, color: Color(0x1ABDCABA)),
              Row(
                children: [
                  Text(
                    price,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DesignTokens.figmaHeroCtaGreen,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.inventory_2_outlined, size: 14, color: _kBody),
                  const SizedBox(width: 6),
                  Text(
                    '${item['stock_count'] ?? item['stock_pct'] ?? 0} units',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _kBody,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: stockTone == 'red'
                          ? const Color(0xFFFFEBEE)
                          : const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: stockTone == 'red'
                            ? const Color(0xFFBA1A1A)
                            : DesignTokens.figmaPinIconGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactProductRow extends StatelessWidget {
  const _CompactProductRow({
    required this.item,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(32),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(48),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: _ProductImage(
                    url: item['image_url'] as String? ?? '',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] as String? ?? '',
                      style: GoogleFonts.manrope(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _kInk,
                      ),
                    ),
                    Text(
                      '${item['pack_label'] ?? ''} · Premium Grade',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 16 / 12,
                        color: _kBody,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item['price'] as String? ?? '',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _kInk,
                    ),
                  ),
                  Text(
                    'LOW STOCK',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: const Color(0xFFBA1A1A),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddProductCta extends StatelessWidget {
  const _AddProductCta({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEFF4FF),
      borderRadius: BorderRadius.circular(32),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: const Color(0xFFBDCABA).withValues(alpha: 0.35),
            radius: 32,
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: DesignTokens.figmaHeroCtaGreen.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: DesignTokens.figmaHeroCtaGreenAlt,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'New Product',
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _kInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Expand your mushroom collection.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 16 / 12,
                    color: _kBody,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({
    required this.url,
    required this.fit,
  });

  final String url;
  final BoxFit fit;

  static const _fallback =
      'https://images.unsplash.com/photo-1515488042361-ee00e0ddd4e4?fm=jpg&fit=crop&w=800&q=80';

  @override
  Widget build(BuildContext context) {
    final u = url.isEmpty ? _fallback : url;
    return Image.network(
      u,
      fit: fit,
      errorBuilder: (_, __, ___) => ColoredBox(
        color: const Color(0xFFEFF4FF),
        child: Icon(Icons.eco_rounded, color: DesignTokens.figmaHeroCtaGreen),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(r);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(_dash(path, 6, 4), paint);
  }

  Path _dash(Path source, double dash, double gap) {
    final metrics = source.computeMetrics();
    final out = Path();
    for (final m in metrics) {
      var d = 0.0;
      while (d < m.length) {
        final next = d + dash;
        out.addPath(m.extractPath(d, next.clamp(0.0, m.length)), Offset.zero);
        d = next + gap;
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _VendorDrawer extends StatelessWidget {
  const _VendorDrawer({required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: const Text('My Products'),
              onTap: () => onSelectTab(0),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Orders'),
              onTap: () => onSelectTab(1),
            ),
            ListTile(
              leading: const Icon(Icons.insights_outlined),
              title: const Text('Insights'),
              onTap: () => onSelectTab(2),
            ),
            ListTile(
              leading: const Icon(Icons.person_rounded),
              title: const Text('Profile'),
              onTap: () => onSelectTab(3),
            ),
          ],
        ),
      ),
    );
  }
}
