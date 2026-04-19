import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/bhoomise_role_bottom_nav.dart';
import '../../data/vendor_store_service.dart';
import '../../navigation/presentation/controllers/partner_shell_controller.dart';

abstract final class _HarvestTokens {
  static const ink = DesignTokens.figmaSectionInk;
  static const muted = Color(0xFF71717A);
  static const body = Color(0xFF3E4A3D);
  static const green = DesignTokens.figmaHeroCtaGreen;
  static const greenAlt = DesignTokens.figmaHeroCtaGreenAlt;
  static const blueSoft = Color(0xFFD9E3F6);
  static const blueTint = Color(0xFFEFF4FF);
  static const shellBg = Color(0xFFF8F9FF);
  static const eyebrowGreen = Color(0xFF006B2C);
}

class _SpeciesOption {
  const _SpeciesOption({
    required this.id,
    required this.chipLabel,
    required this.varietyLabel,
  });

  final String id;
  final String chipLabel;
  final String varietyLabel;
}

const _kSpeciesOptions = <_SpeciesOption>[
  _SpeciesOption(
    id: 'shiitake',
    chipLabel: 'Shiitake',
    varietyLabel: 'Shiitake (Lentinula edodes)',
  ),
  _SpeciesOption(
    id: 'lions_mane',
    chipLabel: "Lion's Mane",
    varietyLabel: "Lion's Mane (Hericium erinaceus)",
  ),
  _SpeciesOption(
    id: 'oyster',
    chipLabel: 'Oyster',
    varietyLabel: 'Oyster (Pleurotus ostreatus)',
  ),
  _SpeciesOption(
    id: 'morel',
    chipLabel: 'Morel',
    varietyLabel: 'Morel (Morchella spp.)',
  ),
  _SpeciesOption(
    id: 'king_trumpet',
    chipLabel: 'King Trumpet',
    varietyLabel: 'King Trumpet (Pleurotus eryngii)',
  ),
];

class _PackOption {
  const _PackOption({
    required this.title,
    required this.subtitle,
    required this.grams,
  });

  final String title;
  final String subtitle;
  final int grams;
}

const _kPackOptions = <_PackOption>[
  _PackOption(title: '200 g', subtitle: 'Retail Standard', grams: 200),
  _PackOption(title: '500 g', subtitle: 'Bulk Consumer', grams: 500),
  _PackOption(title: '1 kg', subtitle: 'Family Pack', grams: 1000),
];

/// Vendor **List Your Harvest** — pack sizes inc. 1 kg, packaged vs bulk, freshness gauge (Figma).
class VendorAddCultivationPage extends StatefulWidget {
  const VendorAddCultivationPage({super.key});

  @override
  State<VendorAddCultivationPage> createState() =>
      _VendorAddCultivationPageState();
}

class _VendorAddCultivationPageState extends State<VendorAddCultivationPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _customSpeciesCtrl = TextEditingController();

  late String _speciesId;
  bool _customSpecies = false;
  bool _packagingPackaged = true;
  int? _packGrams = 200;

  String? _editingSubmissionId;
  bool _loadingEdit = false;

  String? _submissionIdFromArguments() {
    final a = Get.arguments;
    if (a is String && a.isNotEmpty) return a;
    if (a is Map) {
      final s = a['submissionId'];
      if (s is String && s.isNotEmpty) return s;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _speciesId = _kSpeciesOptions.first.id;
    _editingSubmissionId = _submissionIdFromArguments();
    if (!Get.isRegistered<VendorStoreService>()) {
      Get.put(VendorStoreService(), permanent: true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final svc = Get.find<VendorStoreService>();
      await svc.ensurePartnerStoreContext();
      final sid = _editingSubmissionId;
      if (sid != null && mounted) {
        setState(() => _loadingEdit = true);
        final data = await svc.fetchListingSubmission(sid);
        if (!mounted) return;
        if (data == null) {
          setState(() => _loadingEdit = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Listing not found or access denied.')),
          );
          return;
        }
        final status = data['approvalStatus'] as String? ?? 'pending';
        if (status != 'pending') {
          setState(() => _loadingEdit = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                status == 'approved'
                    ? 'This listing is already approved. Manage stock from your dashboard.'
                    : 'Only pending listings can be edited here.',
              ),
            ),
          );
          return;
        }
        final vl = data['varietyLabel'] as String?;
        if (vl != null) {
          _SpeciesOption? match;
          for (final o in _kSpeciesOptions) {
            if (o.varietyLabel == vl) {
              match = o;
              break;
            }
          }
          if (match != null) {
            _speciesId = match.id;
            _customSpecies = false;
          } else {
            _customSpecies = true;
            _customSpeciesCtrl.text = vl;
          }
        }
        final priceMinor = (data['priceMinor'] as num?)?.toInt() ?? 0;
        _priceCtrl.text = priceMinor > 0
            ? (priceMinor % 100 == 0
                ? '${priceMinor ~/ 100}'
                : (priceMinor / 100).toStringAsFixed(2))
            : '';
        _stockCtrl.text = '${(data['stock'] as num?)?.toInt() ?? 0}';
        _descCtrl.text = data['description'] as String? ?? '';
        final pg = (data['packTotalGrams'] as num?)?.toInt();
        if (pg != null &&
            _kPackOptions.any((p) => p.grams == pg)) {
          _packGrams = pg;
        }
        final pk = data['packagingKind'] as String?;
        if (pk == 'open_bulk') _packagingPackaged = false;
        setState(() => _loadingEdit = false);
      }
    });
  }

  String _resolvedVarietyLabel() {
    if (_customSpecies) {
      final t = _customSpeciesCtrl.text.trim();
      return t.isEmpty ? 'Custom species' : t;
    }
    final o = _kSpeciesOptions.firstWhere((e) => e.id == _speciesId);
    return o.varietyLabel;
  }

  Future<void> _publishListing() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final minor = _parseRupeesToMinor(_priceCtrl.text);
    if (minor == null || minor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid base price (₹).')),
      );
      return;
    }
    final stock = int.tryParse(_stockCtrl.text.trim()) ?? 0;
    if (stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter initial stock quantity.')),
      );
      return;
    }
    if (_packGrams == null || _packGrams! <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a pack size.')),
      );
      return;
    }

    final svc = Get.find<VendorStoreService>();
    await svc.ensurePartnerStoreContext();
    final varietyLabel = _resolvedVarietyLabel();
    final title = varietyLabel.split('(').first.trim();
    final desc = _descCtrl.text.trim();
    final packagingKind = _packagingPackaged ? 'packaged' : 'open_bulk';

    try {
      final editId = _editingSubmissionId;
      if (editId != null) {
        await svc.updateListingSubmission(
          submissionId: editId,
          title: title,
          varietyLabel: varietyLabel,
          description: desc,
          priceMinor: minor,
          stock: stock,
          packTotalGrams: _packGrams,
          packagingKind: packagingKind,
        );
      } else {
        await svc.saveListing(
          title: title,
          varietyLabel: varietyLabel,
          description: desc,
          priceMinor: minor,
          stock: stock,
          packTotalGrams: _packGrams,
          packagingKind: packagingKind,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            editId != null
                ? 'Listing updated. It stays in the review queue.'
                : 'Submitted for admin review. It will appear in the catalog after approval.',
          ),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  static int? _parseRupeesToMinor(String raw) {
    final t = raw.trim().replaceAll(RegExp(r'[₹,\s]'), '');
    if (t.isEmpty) return null;
    final v = double.tryParse(t);
    if (v == null) return null;
    return (v * 100).round();
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _descCtrl.dispose();
    _customSpeciesCtrl.dispose();
    super.dispose();
  }

  void _goPartnerTab(int tab) {
    if (tab == 2) return;
    if (tab == 0) {
      Get.offNamed(AppRoutes.partnerShell, arguments: 1);
      return;
    }
    if (tab == 1) {
      Get.offNamed(AppRoutes.partnerShell, arguments: 2);
      return;
    }
    if (tab == 3) {
      Get.offNamed(AppRoutes.partnerShell, arguments: 0);
    }
  }

  void _openCustomSpeciesDialog() async {
    final ctrl = TextEditingController(text: _customSpeciesCtrl.text);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Custom species',
          style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Blue Oyster Cluster',
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() {
        _customSpecies = true;
        _customSpeciesCtrl.text = ctrl.text.trim();
      });
    }
    ctrl.dispose();
  }

  double get _freshnessFactor {
    final h = DateTime.now().hour;
    return (0.72 + (h % 7) * 0.03).clamp(0.65, 0.98);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    const headerH = 72.0;
    final bodyTop = top + headerH + 12;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _HarvestTokens.shellBg,
      bottomNavigationBar: BhoomiseRoleBottomNav(
        partnerFigmaStyle: true,
        vendorHarvestMintNav: true,
        currentIndex: 2,
        onTap: _goPartnerTab,
        items: const [
          BhoomiseBottomNavItem(icon: Icons.inventory_2_outlined, label: 'Inventory'),
          BhoomiseBottomNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
          BhoomiseBottomNavItem(icon: Icons.add_rounded, label: 'Add'),
          BhoomiseBottomNavItem(icon: Icons.insights_outlined, label: 'Insights'),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: const Text('Market dashboard'),
                onTap: () {
                  Navigator.pop(context);
                  Get.offNamed(AppRoutes.partnerShell, arguments: 0);
                },
              ),
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: const Text('Catalog inventory'),
                onTap: () {
                  Navigator.pop(context);
                  Get.offNamed(AppRoutes.partnerShell, arguments: 1);
                },
              ),
              ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: const Text('Harvest requests'),
                onTap: () {
                  Navigator.pop(context);
                  Get.offNamed(AppRoutes.partnerShell, arguments: 2);
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_rounded),
                title: const Text('Profile'),
                onTap: () {
                  Navigator.pop(context);
                  Get.offNamed(AppRoutes.partnerShell, arguments: 3);
                },
              ),
            ],
          ),
        ),
      ),
      body: Stack(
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
                        'NEW ENTRY',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          height: 15 / 10,
                          letterSpacing: 2,
                          color: _HarvestTokens.eyebrowGreen,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _editingSubmissionId != null
                            ? 'Edit listing'
                            : 'List Your Harvest',
                        style: GoogleFonts.manrope(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          height: 1,
                          letterSpacing: -1,
                          color: _HarvestTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Curate your mycelium collection for the marketplace. '
                        'High-quality imagery and precise unit measurements ensure faster sales.',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          height: 29 / 18,
                          color: _HarvestTokens.body,
                        ),
                      ),
                      const SizedBox(height: 28),
                      _UploadPhotoCard(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Photo picker will connect to device gallery.',
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      if (_loadingEdit)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 24),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      _ProductDetailsCard(
                        speciesId: _speciesId,
                        customSpecies: _customSpecies,
                        customSpeciesCtrl: _customSpeciesCtrl,
                        priceCtrl: _priceCtrl,
                        stockCtrl: _stockCtrl,
                        descCtrl: _descCtrl,
                        onSpeciesTap: (id) => setState(() {
                          _speciesId = id;
                          _customSpecies = false;
                        }),
                        onCustomTap: _openCustomSpeciesDialog,
                      ),
                      const SizedBox(height: 24),
                      _PackagingSection(
                        packaged: _packagingPackaged,
                        packGrams: _packGrams,
                        freshnessFactor: _freshnessFactor,
                        onPackagingChanged: (v) =>
                            setState(() => _packagingPackaged = v),
                        onPackSelected: (g) => setState(() => _packGrams = g),
                      ),
                      const SizedBox(height: 28),
                      _PublishGradientButton(
                        label: _editingSubmissionId != null
                            ? 'Save changes'
                            : 'Publish Product',
                        onTap: _publishListing,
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
            child: _HarvestHeaderBar(
              topPadding: top,
              height: headerH,
              onProfile: () {
                if (Get.isRegistered<PartnerShellController>()) {
                  Get.find<PartnerShellController>().setTab(3);
                } else {
                  Get.offNamed(AppRoutes.partnerShell, arguments: 3);
                }
              },
              onMenu: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HarvestHeaderBar extends StatelessWidget {
  const _HarvestHeaderBar({
    required this.topPadding,
    required this.height,
    required this.onProfile,
    required this.onMenu,
  });

  final double topPadding;
  final double height;
  final VoidCallback onProfile;
  final VoidCallback onMenu;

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
              left: 24,
              right: 24,
              bottom: 12,
            ),
            child: SizedBox(
              height: height - 12,
              child: Row(
                children: [
                  IconButton(
                    onPressed: onMenu,
                    icon: Icon(Icons.menu_rounded, color: _HarvestTokens.green),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'MARKETPLACE',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                            color: _HarvestTokens.muted,
                          ),
                        ),
                        Text(
                          'Vendor Portal',
                          style: GoogleFonts.inter(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 28 / 22,
                            letterSpacing: -0.5,
                            color: const Color(0xFF14532D),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'PARTNER',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: _HarvestTokens.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onProfile,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFE4E4E7),
                              border: Border.all(
                                color: _HarvestTokens.green.withValues(alpha: 0.12),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UploadPhotoCard extends StatelessWidget {
  const _UploadPhotoCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(32),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CustomPaint(
            painter: _DashedRoundedRectPainter(
              color: const Color(0xFFBDCABA),
              strokeWidth: 2,
              radius: 6,
            ),
            child: SizedBox(
              height: 155,
              width: double.infinity,
              child: ColoredBox(
                color: _HarvestTokens.blueTint,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.photo_camera_rounded,
                        size: 33, color: _HarvestTokens.green),
                    const SizedBox(height: 8),
                    Text(
                      'Upload Product Image',
                      style: GoogleFonts.manrope(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _HarvestTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Recommended: 1600×900px, PNG or JPG.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 16 / 12,
                        color: _HarvestTokens.body,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductDetailsCard extends StatelessWidget {
  const _ProductDetailsCard({
    required this.speciesId,
    required this.customSpecies,
    required this.customSpeciesCtrl,
    required this.priceCtrl,
    required this.stockCtrl,
    required this.descCtrl,
    required this.onSpeciesTap,
    required this.onCustomTap,
  });

  final String speciesId;
  final bool customSpecies;
  final TextEditingController customSpeciesCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController stockCtrl;
  final TextEditingController descCtrl;
  final ValueChanged<String> onSpeciesTap;
  final VoidCallback onCustomTap;

  @override
  Widget build(BuildContext context) {
    final qty = int.tryParse(stockCtrl.text.trim()) ?? 0;
    final priceMinor =
        _VendorAddCultivationPageState._parseRupeesToMinor(priceCtrl.text) ?? 0;
    final avgQty = qty > 0 ? (qty / _kPackOptions.length).ceil() : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF121C2A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mushroom Species',
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 24 / 18,
              color: _HarvestTokens.ink,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 6,
                runSpacing: 8,
                children: [
                  for (final s in _kSpeciesOptions)
                    _SpeciesChip(
                      label: s.chipLabel,
                      selected: !customSpecies && speciesId == s.id,
                      onTap: () => onSpeciesTap(s.id),
                    ),
                  _SpeciesChip(
                    label: '+ Custom',
                    selected: customSpecies,
                    isCustomStyle: true,
                    onTap: onCustomTap,
                  ),
                ],
              ),
            ),
          ),
          if (customSpecies) ...[
            const SizedBox(height: 12),
            TextField(
              controller: customSpeciesCtrl,
              decoration: InputDecoration(
                labelText: 'Custom name',
                filled: true,
                fillColor: _HarvestTokens.blueTint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(9999),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Inventory & Pricing',
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _HarvestTokens.ink,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _HarvestTokens.blueTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _kPackOptions.length; i++) ...[
                  _InventoryRow(
                    option: _kPackOptions[i],
                    defaultQty: avgQty,
                    stockCtrl: stockCtrl,
                    priceCtrl: priceCtrl,
                  ),
                  if (i != _kPackOptions.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CompactInput(
                  controller: stockCtrl,
                  hint: 'Total Qty',
                  digitsOnly: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactInput(
                  controller: priceCtrl,
                  hint: 'Base ₹',
                  allowDecimal: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Notes (optional)',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _HarvestTokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: descCtrl,
            minLines: 2,
            maxLines: 3,
            style: GoogleFonts.inter(fontSize: 15, color: _HarvestTokens.ink),
            decoration: InputDecoration(
              filled: true,
              fillColor: _HarvestTokens.blueTint,
              hintText: 'Substrate, aroma, harvest notes…',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(20),
            ),
          ),
          if (priceMinor > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Estimated line price ${_kPackOptions.first.title}: '
              '₹${(priceMinor / 100).toStringAsFixed(2)}',
              style: GoogleFonts.inter(
                fontSize: 11,
                height: 15 / 11,
                color: _HarvestTokens.body,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InventoryRow extends StatelessWidget {
  const _InventoryRow({
    required this.option,
    required this.defaultQty,
    required this.stockCtrl,
    required this.priceCtrl,
  });

  final _PackOption option;
  final int defaultQty;
  final TextEditingController stockCtrl;
  final TextEditingController priceCtrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            option.title.replaceAll(' ', ''),
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _HarvestTokens.ink,
            ),
          ),
          Text(
            option.subtitle.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: _HarvestTokens.muted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ReadonlyStat(
                  label: 'STOCK',
                  value: defaultQty > 0 ? '$defaultQty' : '-',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ReadonlyStat(
                  label: 'PRICE ₹',
                  value: priceCtrl.text.trim().isEmpty ? '0.00' : priceCtrl.text.trim(),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: _ReadonlyStat(label: 'DISC %', value: '-'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadonlyStat extends StatelessWidget {
  const _ReadonlyStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: _HarvestTokens.blueTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: _HarvestTokens.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _HarvestTokens.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactInput extends StatelessWidget {
  const _CompactInput({
    required this.controller,
    required this.hint,
    this.digitsOnly = false,
    this.allowDecimal = false,
  });

  final TextEditingController controller;
  final String hint;
  final bool digitsOnly;
  final bool allowDecimal;

  @override
  Widget build(BuildContext context) {
    final formatters = <TextInputFormatter>[
      if (digitsOnly) FilteringTextInputFormatter.digitsOnly,
      if (allowDecimal)
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
    ];
    return TextField(
      controller: controller,
      keyboardType: allowDecimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      inputFormatters: formatters,
      style: GoogleFonts.inter(fontSize: 14, color: _HarvestTokens.ink),
      decoration: InputDecoration(
        filled: true,
        fillColor: _HarvestTokens.blueSoft,
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: const Color(0xFF6B7280)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: BorderSide.none,
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
}

class _SpeciesChip extends StatelessWidget {
  const _SpeciesChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isCustomStyle = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isCustomStyle;

  @override
  Widget build(BuildContext context) {
    if (isCustomStyle) {
      return Material(
        color: selected ? const Color(0xFFD9E3F6) : _HarvestTokens.blueTint,
        borderRadius: BorderRadius.circular(9999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(
                color: selected
                    ? _HarvestTokens.green.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Text(
              '+ Custom',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _HarvestTokens.green,
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: selected ? const Color(0xFF7FFC97) : _HarvestTokens.blueTint,
      borderRadius: BorderRadius.circular(9999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9999),
            border: selected
                ? Border.all(color: _HarvestTokens.green.withValues(alpha: 0.2))
                : null,
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 20 / 14,
              color: selected ? const Color(0xFF002109) : _HarvestTokens.body,
            ),
          ),
        ),
      ),
    );
  }
}

class _PackagingSection extends StatelessWidget {
  const _PackagingSection({
    required this.packaged,
    required this.packGrams,
    required this.freshnessFactor,
    required this.onPackagingChanged,
    required this.onPackSelected,
  });

  final bool packaged;
  final int? packGrams;
  final double freshnessFactor;
  final ValueChanged<bool> onPackagingChanged;
  final ValueChanged<int> onPackSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _HarvestTokens.green.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.inventory_outlined, color: _HarvestTokens.green, size: 20),
              const SizedBox(width: 12),
              Text(
                'Packaging & Unit',
                style: GoogleFonts.manrope(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 32 / 24,
                  color: _HarvestTokens.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _HarvestTokens.blueTint,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Material(
                    color: packaged ? Colors.white : Colors.transparent,
                    elevation: packaged ? 1 : 0,
                    shadowColor: Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(9999),
                    child: InkWell(
                      onTap: () => onPackagingChanged(true),
                      borderRadius: BorderRadius.circular(9999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: Text(
                            'Packaged',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight:
                                  packaged ? FontWeight.w700 : FontWeight.w500,
                              color: packaged
                                  ? _HarvestTokens.green
                                  : _HarvestTokens.body,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => onPackagingChanged(false),
                    borderRadius: BorderRadius.circular(9999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: Text(
                          'Open / Bulk',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight:
                                packaged ? FontWeight.w500 : FontWeight.w700,
                            color: !packaged
                                ? _HarvestTokens.green
                                : _HarvestTokens.body,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'PRE-PACKAGED SIZE',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: _HarvestTokens.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            packGrams == null
                ? '-'
                : packGrams! >= 1000
                    ? '${(packGrams! / 1000).toStringAsFixed(packGrams == 1000 ? 0 : 1)}kg'
                    : '${packGrams!}g',
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _HarvestTokens.ink,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: _HarvestTokens.blueSoft, height: 22),
          Text(
            'COMBINATION SUMMARY',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: _HarvestTokens.muted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Active variants',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: _HarvestTokens.body,
                ),
              ),
              Text(
                '${_kPackOptions.length} sizes',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _HarvestTokens.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Marketable Stock',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: _HarvestTokens.body,
                ),
              ),
              Text(
                '> 999kg',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _HarvestTokens.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'SELECT PACK SIZE',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: _HarvestTokens.body,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              for (final p in _kPackOptions)
                _PackTile(
                  option: p,
                  selected: packGrams == p.grams,
                  onTap: () => onPackSelected(p.grams),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Divider(color: _HarvestTokens.blueSoft, height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Harvest Window',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _HarvestTokens.ink,
                ),
              ),
              Text(
                'Today',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _HarvestTokens.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: const Color(0xFF62DF7D)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: freshnessFactor.clamp(0.0, 1.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _HarvestTokens.green,
                          boxShadow: [
                            BoxShadow(
                              color: _HarvestTokens.green.withValues(alpha: 0.4),
                              blurRadius: 8,
                            ),
                          ],
                          borderRadius: BorderRadius.circular(9999),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mushrooms are most premium when listed within 24 hours of harvest. '
            'This gauge affects your Freshness Score in the gallery.',
            style: GoogleFonts.inter(
              fontSize: 11,
              height: 14 / 11,
              color: _HarvestTokens.body,
            ),
          ),
        ],
      ),
    );
  }
}

class _PackTile extends StatelessWidget {
  const _PackTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _PackOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : _HarvestTokens.blueTint,
      borderRadius: BorderRadius.circular(32),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: selected ? DesignTokens.figmaHeroCtaGreenAlt : Colors.transparent,
              width: 2,
            ),
          ),
          padding: const EdgeInsets.all(16),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                option.title,
                style: GoogleFonts.manrope(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 28 / 20,
                  color: selected ? _HarvestTokens.green : _HarvestTokens.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                option.subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  height: 15 / 10,
                  color: _HarvestTokens.body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PublishGradientButton extends StatelessWidget {
  const _PublishGradientButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9999),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_HarvestTokens.green, _HarvestTokens.greenAlt],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9999),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 28 / 18,
                    color: Colors.white,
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
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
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
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
