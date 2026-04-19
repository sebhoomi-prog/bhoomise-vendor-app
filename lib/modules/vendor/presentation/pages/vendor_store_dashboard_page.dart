import 'dart:convert';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../navigation/presentation/controllers/partner_shell_controller.dart';
import '../controllers/vendor_dashboard_controller.dart';

Map<String, dynamic> _mergeVendorLiveStats(
  Map<String, dynamic> d,
  VendorDashboardController? dash,
) {
  if (dash == null) return d;
  final out = Map<String, dynamic>.from(d);
  final stats = Map<String, dynamic>.from(d['stats'] as Map? ?? {});
  final ord = Map<String, dynamic>.from(stats['active_orders'] as Map? ?? {});
  final prod = Map<String, dynamic>.from(stats['total_products'] as Map? ?? {});
  ord['value'] = '${dash.activeOrdersCount.value}';
  prod['value'] = '${dash.inventorySkuCount.value}';
  stats['active_orders'] = ord;
  stats['total_products'] = prod;
  out['stats'] = stats;
  return out;
}

/// Vendor **Cultivator Console** — Figma frame + CSS export (Manrope / Inter, bento grid).
class VendorStoreDashboardPage extends StatelessWidget {
  const VendorStoreDashboardPage({super.key});

  static const _kInk = DesignTokens.figmaSectionInk;
  static const _kMuted = DesignTokens.figmaStoreMeta;
  static const _kBody = Color(0xFF3E4A3D);
  static const _kBlueFill = DesignTokens.figmaCategoryCard;
  static const _kBlueSoft = Color(0xFFD9E3F6);
  static const _kTrack = Color(0xFFE6EEFF);
  static const _kGreen = DesignTokens.figmaHeroCtaGreen;
  static const _kGreenAlt = DesignTokens.figmaHeroCtaGreenAlt;
  static const _kAccentLime = DesignTokens.figmaAccentLime;
  static const _kCardShadow = Color(0x0A121C2A);
  static const _kRedStock = Color(0xFFBA1A1A);

  Future<Map<String, dynamic>> _load() async {
    final raw = await rootBundle.loadString(
      'assets/mock_api/store/vendor_dashboard.json',
    );
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return m['data'] as Map<String, dynamic>? ?? {};
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final headerH = 72.0;
    final bodyTop = topInset + headerH + 24;

    // No nested [Scaffold] — this page lives inside [PartnerShellPage]'s scaffold;
    // a second scaffold often shows default grey Material stripes behind the scroll view.
    return ColoredBox(
      color: DesignTokens.figmaHeaderFrostTint,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          final d = snap.data!;
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        bodyTop,
                        24,
                        128 + MediaQuery.paddingOf(context).bottom,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HeroBlock(data: d),
                            const SizedBox(height: 48),
                            Obx(() {
                              final dash =
                                  Get.isRegistered<VendorDashboardController>()
                                      ? Get.find<VendorDashboardController>()
                                      : null;
                              return _BentoStats(
                                data: _mergeVendorLiveStats(d, dash),
                              );
                            }),
                            const SizedBox(height: 48),
                            _PerformanceSection(data: d),
                            const SizedBox(height: 48),
                            _ActiveCurationsSection(data: d),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _CultivatorTopBar(
                  height: headerH,
                  topPadding: topInset,
                  onBag: () {
                    if (Get.isRegistered<PartnerShellController>()) {
                      Get.find<PartnerShellController>().setTab(2);
                    } else {
                      Get.offNamed(AppRoutes.partnerShell, arguments: 2);
                    }
                  },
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
      ),
    );
  }
}

class _CultivatorTopBar extends StatelessWidget {
  const _CultivatorTopBar({
    required this.height,
    required this.topPadding,
    required this.onBag,
    required this.onProfile,
  });

  final double height;
  final double topPadding;
  final VoidCallback onBag;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF8F9FF),
                Color(0xFFEFF4FF),
              ],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              top: topPadding,
              left: 24,
              right: 24,
              bottom: 16,
            ),
            child: SizedBox(
              height: height - 16,
              child: Row(
                children: [
                  Icon(Icons.eco_rounded, color: VendorStoreDashboardPage._kGreen, size: 22),
                  const SizedBox(width: 12),
                  const Spacer(),
                  IconButton(
                    onPressed: onBag,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    icon: Icon(
                      Icons.shopping_bag_outlined,
                      color: DesignTokens.figmaLabelMuted,
                      size: 20,
                    ),
                  ),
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
                          border: Border.all(
                            color: VendorStoreDashboardPage._kGreen.withValues(alpha: 0.2),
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

class _HeroBlock extends StatelessWidget {
  const _HeroBlock({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final accent = data['headline_accent'] as String? ?? 'Overview';
    final line1 = data['headline_line1'] as String? ?? 'Spore Growth';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          (data['eyebrow'] as String? ?? 'CULTIVATOR CONSOLE').toUpperCase(),
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            height: 15 / 10,
            letterSpacing: 2,
            color: VendorStoreDashboardPage._kMuted,
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            style: GoogleFonts.manrope(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              height: 40 / 36,
              letterSpacing: -1.8,
              color: VendorStoreDashboardPage._kInk,
            ),
            children: [
              TextSpan(text: '$line1 '),
              TextSpan(
                text: accent,
                style: GoogleFonts.manrope(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  height: 40 / 36,
                  letterSpacing: -1.8,
                  color: VendorStoreDashboardPage._kGreen,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _HeroPillButton(
                background: VendorStoreDashboardPage._kBlueSoft,
                foreground: VendorStoreDashboardPage._kInk,
                icon: Icons.local_shipping_outlined,
                label: 'View Orders',
                onTap: () =>
                    Get.offNamed(AppRoutes.partnerShell, arguments: 2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _HeroPillButton(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    VendorStoreDashboardPage._kGreen,
                    VendorStoreDashboardPage._kGreenAlt,
                  ],
                ),
                foreground: Colors.white,
                icon: Icons.add,
                label: 'Add New Product',
                onTap: () => Get.toNamed(AppRoutes.vendorAddCultivation),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroPillButton extends StatelessWidget {
  const _HeroPillButton({
    required this.foreground,
    required this.icon,
    required this.label,
    required this.onTap,
    this.background,
    this.gradient,
  });

  final Color? background;
  final Gradient? gradient;
  final Color foreground;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9999),
        child: Ink(
          height: 72,
          decoration: BoxDecoration(
            color: background,
            gradient: gradient,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 24 / 16,
                      color: foreground,
                    ),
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

class _BentoStats extends StatelessWidget {
  const _BentoStats({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final stats = data['stats'] as Map<String, dynamic>? ?? {};
    final rev = stats['total_revenue'] as Map<String, dynamic>? ?? {};
    final ord = stats['active_orders'] as Map<String, dynamic>? ?? {};
    final prod = stats['total_products'] as Map<String, dynamic>? ?? {};
    final tip = data['curator_tip'] as Map<String, dynamic>? ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RevenueCard(
          label: rev['label'] as String? ?? '',
          value: rev['value'] as String? ?? '',
          trend: rev['trend_pct'] as String? ?? '',
          trendHint: rev['trend_hint'] as String? ?? '',
        ),
        const SizedBox(height: 24),
        _ActiveOrdersCard(
          label: ord['label'] as String? ?? '',
          value: ord['value'] as String? ?? '',
          extra: ord['avatar_extra'] as String? ?? '',
        ),
        const SizedBox(height: 24),
        _TotalProductsCard(
          label: prod['label'] as String? ?? '',
          value: prod['value'] as String? ?? '',
          capacityPct: (prod['capacity_pct'] as num?)?.toInt() ?? 75,
        ),
        const SizedBox(height: 24),
        _CuratorTipCard(
          eyebrow: tip['eyebrow'] as String? ?? '',
          body: tip['body'] as String? ?? '',
          cta: tip['cta'] as String? ?? '',
          onCta: () {
            Get.snackbar(
              'Boost listing',
              'Promotions will be available when campaigns go live.',
              snackPosition: SnackPosition.BOTTOM,
            );
          },
        ),
      ],
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.child,
    this.background = Colors.white,
  });

  final Widget child;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: VendorStoreDashboardPage._kCardShadow,
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({
    required this.label,
    required this.value,
    required this.trend,
    required this.trendHint,
  });

  final String label;
  final String value;
  final String trend;
  final String trendHint;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 16 / 11,
                letterSpacing: 1.1,
                color: VendorStoreDashboardPage._kMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                height: 40 / 36,
                color: VendorStoreDashboardPage._kInk,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.trending_up_rounded, size: 20, color: VendorStoreDashboardPage._kGreen),
                const SizedBox(width: 4),
                Text(
                  '▲ $trend $trendHint',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 20 / 14,
                    color: VendorStoreDashboardPage._kGreen,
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

class _ActiveOrdersCard extends StatelessWidget {
  const _ActiveOrdersCard({
    required this.label,
    required this.value,
    required this.extra,
  });

  final String label;
  final String value;
  final String extra;

  @override
  Widget build(BuildContext context) {
    const avatars = [
      'https://images.unsplash.com/photo-1494790108377-be9c29b29330?fm=jpg&fit=crop&w=128&q=80',
      'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?fm=jpg&fit=crop&w=128&q=80',
      'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?fm=jpg&fit=crop&w=128&q=80',
    ];
    return _CardShell(
      background: VendorStoreDashboardPage._kBlueFill,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 16 / 11,
                letterSpacing: 1.1,
                color: VendorStoreDashboardPage._kMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                height: 40 / 36,
                color: VendorStoreDashboardPage._kInk,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 32,
              width: 32 + 20.0 * (avatars.length - 1) + 4 + 36,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = 0; i < avatars.length; i++)
                    Positioned(
                      left: i * 20.0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          image: DecorationImage(
                            image: NetworkImage(avatars[i]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: avatars.length * 20.0 + 4,
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: VendorStoreDashboardPage._kGreenAlt,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        extra,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalProductsCard extends StatelessWidget {
  const _TotalProductsCard({
    required this.label,
    required this.value,
    required this.capacityPct,
  });

  final String label;
  final String value;
  final int capacityPct;

  @override
  Widget build(BuildContext context) {
    final fill = (capacityPct.clamp(0, 100)) / 100.0;
    return _CardShell(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 16 / 11,
                letterSpacing: 1.1,
                color: VendorStoreDashboardPage._kMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                height: 40 / 36,
                color: VendorStoreDashboardPage._kInk,
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(9999),
              child: SizedBox(
                height: 4,
                child: Stack(
                  children: [
                    Container(color: VendorStoreDashboardPage._kTrack),
                    FractionallySizedBox(
                      widthFactor: fill,
                      child: Container(color: VendorStoreDashboardPage._kGreen),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Inventory capacity: $capacityPct%',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 16 / 12,
                color: VendorStoreDashboardPage._kBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CuratorTipCard extends StatelessWidget {
  const _CuratorTipCard({
    required this.eyebrow,
    required this.body,
    required this.cta,
    required this.onCta,
  });

  final String eyebrow;
  final String body;
  final String cta;
  final VoidCallback onCta;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: VendorStoreDashboardPage._kGreen,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 25,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Opacity(
                opacity: 0.12,
                child: CustomPaint(painter: _RadialGlowPainter()),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 15 / 10,
                    letterSpacing: 3,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  style: GoogleFonts.manrope(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 28 / 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: onCta,
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: VendorStoreDashboardPage._kGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                  child: Text(
                    cta,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 16 / 12,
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

class _RadialGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.85, size.height * 0.1);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.5),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: c, radius: size.shortestSide * 0.9));
    canvas.drawCircle(c, size.shortestSide * 0.85, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PerformanceSection extends StatelessWidget {
  const _PerformanceSection({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final perf = data['performance'] as Map<String, dynamic>? ?? {};
    final recent = data['recent_log'] as Map<String, dynamic>? ?? {};
    final norms = (perf['bar_norms'] as List<dynamic>? ?? const [0.35, 0.55, 0.42, 0.95, 0.48])
        .map((e) => (e as num).toDouble())
        .toList();
    final tooltipIx = (perf['tooltip_index'] as num?)?.toInt() ?? 5;
    final axis = (perf['axis_labels'] as List<dynamic>? ?? const ['00:00', '10:00', '14:00', '20:00', 'Now'])
        .map((e) => e.toString())
        .toList();
    final tooltipLines = (perf['tooltip_lines'] as List<dynamic>? ?? const ['2:00 PM', '74.2'])
        .map((e) => e.toString())
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TodayPerformanceCard(
          title: perf['title'] as String? ?? "Today's Performance",
          live: perf['live'] as bool? ?? true,
          periodLabel: perf['period_label'] as String? ?? 'Last 24h',
          barNorms: norms,
          tooltipIndex: tooltipIx,
          tooltipLines: tooltipLines,
          axisLabels: axis,
        ),
        const SizedBox(height: 24),
        _RecentLogCard(recent: recent),
      ],
    );
  }
}

class _TodayPerformanceCard extends StatelessWidget {
  const _TodayPerformanceCard({
    required this.title,
    required this.live,
    required this.periodLabel,
    required this.barNorms,
    required this.tooltipIndex,
    required this.tooltipLines,
    required this.axisLabels,
  });

  final String title;
  final bool live;
  final String periodLabel;
  final List<double> barNorms;
  final int tooltipIndex;
  final List<String> tooltipLines;
  final List<String> axisLabels;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VendorStoreDashboardPage._kBlueFill,
        borderRadius: BorderRadius.circular(32),
      ),
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 28 / 20,
                    color: VendorStoreDashboardPage._kInk,
                  ),
                ),
              ),
              if (live)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: VendorStoreDashboardPage._kAccentLime,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    'LIVE',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      height: 15 / 10,
                      letterSpacing: 1,
                      color: VendorStoreDashboardPage._kGreen,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      periodLabel,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: VendorStoreDashboardPage._kMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.expand_more_rounded, size: 18, color: VendorStoreDashboardPage._kMuted),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 200,
            child: _BarChartMock(
              norms: barNorms,
              tooltipIndex: tooltipIndex,
              tooltipLines: tooltipLines,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: axisLabels
                .map(
                  (l) => Expanded(
                    child: Text(
                      l,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 15 / 10,
                        color: VendorStoreDashboardPage._kMuted,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _BarChartMock extends StatelessWidget {
  const _BarChartMock({
    required this.norms,
    required this.tooltipIndex,
    required this.tooltipLines,
  });

  final List<double> norms;
  final int tooltipIndex;
  final List<String> tooltipLines;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final h = c.maxHeight;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(norms.length, (i) {
            final n = norms[i];
            final barH = h * n;
            final isTip = i == tooltipIndex;
            final fill = isTip
                ? VendorStoreDashboardPage._kGreenAlt.withValues(alpha: 0.85)
                : VendorStoreDashboardPage._kGreen.withValues(alpha: 0.12 + (i % 3) * 0.08);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    if (isTip)
                      Positioned(
                        bottom: barH + 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: VendorStoreDashboardPage._kInk,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: tooltipLines
                                .map(
                                  (t) => Text(
                                    t,
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      height: 15 / 10,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                    Container(
                      height: barH,
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _RecentLogCard extends StatelessWidget {
  const _RecentLogCard({required this.recent});

  final Map<String, dynamic> recent;

  Color _dot(String? key) {
    switch (key) {
      case 'accent':
        return VendorStoreDashboardPage._kGreenAlt;
      case 'muted':
        return VendorStoreDashboardPage._kMuted;
      default:
        return VendorStoreDashboardPage._kGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = recent['title'] as String? ?? 'Recent Log';
    final entries = (recent['entries'] as List<dynamic>? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
    final footer = recent['footer_link'] as String? ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0x26BDCABA)),
        boxShadow: [
          BoxShadow(
            color: VendorStoreDashboardPage._kCardShadow,
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 28 / 20,
              color: VendorStoreDashboardPage._kInk,
            ),
          ),
          const SizedBox(height: 24),
          ...entries.map((e) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _dot(e['dot'] as String?),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e['title'] as String? ?? '',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 20 / 14,
                            color: VendorStoreDashboardPage._kInk,
                          ),
                        ),
                        Text(
                          '${e['subtitle'] as String? ?? ''} · ${e['time'] as String? ?? ''}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 16 / 12,
                            color: VendorStoreDashboardPage._kBody,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          Center(
            child: TextButton(
              onPressed: () {
                Get.snackbar('Audit log', 'Full history will sync with your backend.');
              },
              child: Text(
                footer,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 20 / 14,
                  color: VendorStoreDashboardPage._kGreen,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveCurationsSection extends StatelessWidget {
  const _ActiveCurationsSection({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final block = data['active_curations'] as Map<String, dynamic>? ?? {};
    final featured = block['featured'] as Map<String, dynamic>? ?? {};
    final rows = (block['rows'] as List<dynamic>? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                block['title'] as String? ?? 'Active Curations',
                style: GoogleFonts.manrope(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 36 / 30,
                  letterSpacing: -0.75,
                  color: VendorStoreDashboardPage._kInk,
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Get.offNamed(AppRoutes.partnerShell, arguments: 1),
              child: Text(
                block['manage_link'] as String? ?? 'Manage Catalog',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 20 / 14,
                  decoration: TextDecoration.underline,
                  color: VendorStoreDashboardPage._kGreen,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        _FeaturedProductCard(featured: featured),
        const SizedBox(height: 24),
        ...rows.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _CompactProductRow(row: r),
            )),
        _DashedCreateListing(
          label: block['create_cta'] as String? ?? 'Create New Listing',
          onTap: () => Get.toNamed(AppRoutes.vendorAddCultivation),
        ),
      ],
    );
  }
}

class _FeaturedProductCard extends StatelessWidget {
  const _FeaturedProductCard({required this.featured});

  final Map<String, dynamic> featured;

  @override
  Widget build(BuildContext context) {
    final imageUrl = featured['image_url'] as String? ?? '';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0x1ABDCABA)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x0F121C2A),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 340 / 256,
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: VendorStoreDashboardPage._kTrack),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: VendorStoreDashboardPage._kAccentLime,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        (featured['badge'] as String? ?? '').toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: const Color(0xFF005320),
                        ),
                      ),
                    ),
                    Text(
                      featured['price'] as String? ?? '',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: VendorStoreDashboardPage._kGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  featured['name'] as String? ?? '',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 32 / 24,
                    color: VendorStoreDashboardPage._kInk,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  featured['description'] as String? ?? '',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    height: 23 / 14,
                    color: VendorStoreDashboardPage._kBody,
                  ),
                ),
                const SizedBox(height: 32),
                const Divider(height: 1, color: Color(0x1ABDCABA)),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (featured['status_label'] as String? ?? 'LISTING HEALTH').toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: VendorStoreDashboardPage._kMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(9999),
                            child: SizedBox(
                              height: 4,
                              width: 96,
                              child: Stack(
                                children: [
                                  Container(color: VendorStoreDashboardPage._kTrack),
                                  FractionallySizedBox(
                                    widthFactor: 0.85,
                                    child: Container(color: VendorStoreDashboardPage._kGreen),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.toNamed(AppRoutes.vendorAddCultivation),
                      icon: Icon(Icons.edit_outlined, color: VendorStoreDashboardPage._kGreen),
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

class _CompactProductRow extends StatelessWidget {
  const _CompactProductRow({required this.row});

  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final out = row['stock_state'] == 'out';
    final url = row['image_url'] as String? ?? '';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0x1ABDCABA)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipOval(
            child: Container(
              width: 64,
              height: 64,
              color: VendorStoreDashboardPage._kTrack,
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.image_not_supported_outlined,
                  color: VendorStoreDashboardPage._kMuted,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row['name'] as String? ?? '',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 20 / 14,
                    color: VendorStoreDashboardPage._kInk,
                  ),
                ),
                Text(
                  row['subtitle'] as String? ?? '',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 16 / 12,
                    color: VendorStoreDashboardPage._kBody,
                  ),
                ),
              ],
            ),
          ),
          if (out)
            Icon(Icons.cancel_rounded, color: VendorStoreDashboardPage._kRedStock, size: 18)
          else
            Icon(Icons.more_vert_rounded, color: VendorStoreDashboardPage._kBody, size: 18),
        ],
      ),
    );
  }
}

class _DashedCreateListing extends StatelessWidget {
  const _DashedCreateListing({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: CustomPaint(
          painter: _DashedRoundedRectPainter(
            color: const Color(0x4DBDCABA),
            strokeWidth: 2,
            radius: 32,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_circle_outline_rounded, color: VendorStoreDashboardPage._kMuted, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 16 / 12,
                    color: VendorStoreDashboardPage._kMuted,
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

class _DashedRoundedRectPainter extends CustomPainter {
  _DashedRoundedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(strokeWidth / 2, strokeWidth / 2, size.width - strokeWidth, size.height - strokeWidth),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(r);
    final dashed = _dashPath(path, 6, 4);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawPath(dashed, paint);
  }

  Path _dashPath(Path source, double dash, double gap) {
    final metrics = source.computeMetrics();
    final out = Path();
    for (final m in metrics) {
      double d = 0;
      while (d < m.length) {
        final next = d + dash;
        out.addPath(m.extractPath(d, next.clamp(0, m.length)), Offset.zero);
        d = next + gap;
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
