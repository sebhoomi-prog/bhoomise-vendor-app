import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../app/routes/app_routes.dart';
import '../../../../../core/constants/app_strings.dart';
import '../../../../../core/notifications/in_app_notifications.dart';
import '../../../../../core/session/app_role.dart';
import '../../../../../core/session/app_session_service.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../../../features/auth/presentation/controllers/auth_controller.dart';
import '../../../data/vendor_store_service.dart';
import '../../../presentation/controllers/vendor_dashboard_controller.dart';

const Color _kGreen = Color(0xFF006B2C);
const Color _kGreenAlt = Color(0xFF00873A);
const Color _kInk = Color(0xFF121C2A);
const Color _kMeta = Color(0xFF5D5D4E);
const Color _kMetricsBg = Color(0xFFEFF4FF);
const Color _kIconWell = Color(0xFFDEE9FC);
const Color _kChevron = Color(0xFFBDCABA);
const Color _kDivider = Color(0x26BDCABA); // rgba(189,202,186,0.15) approx
const String _kDefaultStoreName = 'Green Earth Mycelium';
const String _kDefaultVendorName = 'Sam Green';

/// Partner shell **Profile** tab — Figma vendor profile (store identity, metrics, management).
class PartnerAccountPage extends StatelessWidget {
  const PartnerAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    const headerH = 64.0;
    final scrollTop = topInset + headerH + 32;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 100;

    return Scaffold(
      backgroundColor: DesignTokens.figmaHeaderFrostTint,
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, scrollTop, 24, bottomPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _VendorIdentitySection(),
                  const SizedBox(height: 24),
                  const _VendorAlertsSection(),
                  const SizedBox(height: 40),
                  const _MetricsSection(),
                  const SizedBox(height: 40),
                  const _StoreManagementSection(),
                  const SizedBox(height: 40),
                  const _SwitchToCustomerButton(),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _VendorProfileHeader(
              topInset: topInset,
              height: headerH,
            ),
          ),
        ],
      ),
    );
  }
}

class _VendorProfileHeader extends StatelessWidget {
  const _VendorProfileHeader({
    required this.topInset,
    required this.height,
  });

  final double topInset;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(24, topInset + 16, 24, 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FF).withValues(alpha: 0.7),
          ),
          child: SizedBox(
            height: height - 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    AppStrings.navProfile,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 24,
                      height: 32 / 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      color: _kGreen,
                    ),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Settings — coming soon')),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.settings_outlined,
                        size: 20,
                        color: _kGreen,
                      ),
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

class _VendorIdentitySection extends StatefulWidget {
  const _VendorIdentitySection();

  @override
  State<_VendorIdentitySection> createState() => _VendorIdentitySectionState();
}

class _VendorIdentitySectionState extends State<_VendorIdentitySection> {
  bool _uploading = false;

  Future<void> _pickAndUpload(BuildContext context) async {
    if (!Get.isRegistered<VendorStoreService>()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store service not ready — reopen Partner shell.')),
      );
      return;
    }
    final svc = Get.find<VendorStoreService>();
    await svc.ensurePartnerStoreContext();
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      imageQuality: 85,
    );
    if (xFile == null) return;
    final bytes = await xFile.readAsBytes();
    setState(() => _uploading = true);
    try {
      await svc.uploadStoreCoverPhoto(
        bytes: bytes,
        mimeTypeHint: xFile.mimeType ?? 'image/jpeg',
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Store photo updated')),
        );
      }
    } on Object catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not upload: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: SizedBox(
            width: 128,
            height: 128,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Obx(() {
                  if (!Get.isRegistered<VendorStoreService>()) {
                    return _storePlaceholder(context);
                  }
                  final sid = Get.find<VendorStoreService>().storeId.value;
                  if (sid == null || sid.isEmpty) {
                    return _storePlaceholder(context);
                  }
                  return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('stores')
                        .doc(sid)
                        .snapshots(),
                    builder: (ctx, snap) {
                      final url =
                          snap.data?.data()?['storePhotoUrl'] as String?;
                      final child = (url != null && url.isNotEmpty)
                          ? Image.network(
                              url,
                              fit: BoxFit.cover,
                              width: 128,
                              height: 128,
                              errorBuilder: (_, __, ___) =>
                                  _storePlaceholder(context),
                            )
                          : _storePlaceholder(context);
                      return GestureDetector(
                        onTap: _uploading ? null : () => _pickAndUpload(context),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 128,
                              height: 128,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(48),
                                border:
                                    Border.all(color: Colors.white, width: 4),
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
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(44),
                                child: child,
                              ),
                            ),
                            if (_uploading)
                              Container(
                                width: 128,
                                height: 128,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(44),
                                  color:
                                      Colors.black.withValues(alpha: 0.35),
                                ),
                                child: const Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                }),
                Positioned(
                  right: -8,
                  bottom: -8,
                  child: Container(
                    width: 29,
                    height: 29,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [_kGreen, _kGreenAlt],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Obx(() {
          final vendorName = _kDefaultVendorName;

          final storeBlock = Get.isRegistered<VendorStoreService>()
              ? Builder(
                  builder: (ctx) {
                    final sid =
                        Get.find<VendorStoreService>().storeId.value;
                    if (sid == null || sid.isEmpty) {
                      return Text(
                        _kDefaultStoreName,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.manrope(
                          fontSize: 30,
                          height: 36 / 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.75,
                          color: _kInk,
                        ),
                      );
                    }
                    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('stores')
                          .doc(sid)
                          .snapshots(),
                      builder: (ctx, snap) {
                        final name = snap.data?.data()?['name'] as String?;
                        final label =
                            (name != null && name.isNotEmpty)
                                ? name
                                : _kDefaultStoreName;
                        return Text(
                          label,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.manrope(
                            fontSize: 30,
                            height: 36 / 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.75,
                            color: _kInk,
                          ),
                        );
                      },
                    );
                  },
                )
              : Text(
                  _kDefaultStoreName,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: 30,
                    height: 36 / 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.75,
                    color: _kInk,
                  ),
                );

          return Column(
            children: [
              storeBlock,
              const SizedBox(height: 4),
              Text(
                vendorName,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  height: 28 / 18,
                  fontWeight: FontWeight.w400,
                  color: _kMeta,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _kGreenAlt.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _kGreen.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 12, color: _kGreen),
                    const SizedBox(width: 6),
                    Text(
                      'TOP RATED VENDOR',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        height: 15 / 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: _kGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _storePlaceholder(BuildContext context) {
    return ColoredBox(
      color: _kMetricsBg,
      child: Center(
        child: Text(
          'STORE',
          style: GoogleFonts.manrope(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
            color: _kGreen.withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}

class _VendorAlertsSection extends StatelessWidget {
  const _VendorAlertsSection();

  String _timeShort(Timestamp? t) {
    if (t == null) return '';
    final d = t.toDate().toLocal();
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return const SizedBox.shrink();
    }
    final inbox = InAppNotifications();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 12),
          child: Text(
            'MESSAGES · ADMIN',
            style: GoogleFonts.inter(
              fontSize: 11,
              height: 16 / 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: _kMeta,
            ),
          ),
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: inbox.watchForUser(uid, limit: 8),
          builder: (context, snap) {
            if (snap.hasError) {
              return Text(
                'Could not load messages',
                style: GoogleFonts.inter(fontSize: 13, color: _kMeta),
              );
            }
            if (!snap.hasData || snap.data!.docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _kMetricsBg,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  'No admin messages yet — listing decisions appear here.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    height: 20 / 13,
                    color: _kMeta,
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final d in snap.data!.docs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _kDivider,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.mark_email_unread_outlined,
                              size: 20, color: _kGreen),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.data()['title'] as String? ?? 'Notice',
                                  style: GoogleFonts.manrope(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: _kInk,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  d.data()['body'] as String? ?? '',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    height: 16 / 12,
                                    color: _kMeta,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _timeShort(d.data()['createdAt'] as Timestamp?),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _kMeta,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MetricsSection extends StatelessWidget {
  const _MetricsSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: _kMetricsBg,
        borderRadius: BorderRadius.circular(32),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _MetricColumn(
              label: 'TOTAL EARNINGS',
              valueWidget: Text(
                '\$12,480',
                style: GoogleFonts.manrope(
                  fontSize: 20,
                  height: 28 / 20,
                  fontWeight: FontWeight.w700,
                  color: _kGreen,
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 1,
              height: 62,
              color: _kDivider,
            ),
          ),
          Expanded(
            child: _MetricColumn(
              label: 'SHOP RATING',
              valueWidget: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '4.9',
                    style: GoogleFonts.manrope(
                      fontSize: 20,
                      height: 28 / 20,
                      fontWeight: FontWeight.w700,
                      color: _kInk,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.star_rounded, size: 18, color: _kGreen),
                ],
              ),
            ),
          ),
          Center(
            child: Container(
              width: 1,
              height: 62,
              color: _kDivider,
            ),
          ),
          Expanded(
            child: _MetricColumn(
              label: 'ACTIVE LISTINGS',
              valueWidget: Obx(() {
                final n = Get.isRegistered<VendorDashboardController>()
                    ? Get.find<VendorDashboardController>()
                        .inventorySkuCount
                        .value
                    : null;
                return Text(
                  n != null ? '$n' : '—',
                  style: GoogleFonts.manrope(
                    fontSize: 20,
                    height: 28 / 20,
                    fontWeight: FontWeight.w700,
                    color: _kInk,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.valueWidget,
  });

  final String label;
  final Widget valueWidget;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: GoogleFonts.inter(
            fontSize: 10,
            height: 15 / 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: _kMeta,
          ),
        ),
        const SizedBox(height: 4),
        valueWidget,
      ],
    );
  }
}

class _StoreManagementSection extends StatelessWidget {
  const _StoreManagementSection();

  @override
  Widget build(BuildContext context) {
    void soon(String label) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label — coming soon')),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 16),
          child: Text(
            'STORE MANAGEMENT',
            style: GoogleFonts.inter(
              fontSize: 11,
              height: 16 / 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: _kMeta,
            ),
          ),
        ),
        _MgmtRow(
          icon: Icons.storefront_outlined,
          title: 'Store Settings',
          onTap: () => Get.toNamed(AppRoutes.profileEdit),
        ),
        const SizedBox(height: 8),
        _MgmtRow(
          icon: Icons.payments_outlined,
          title: 'Payout Methods',
          onTap: () => soon('Payout Methods'),
        ),
        const SizedBox(height: 8),
        _MgmtRow(
          icon: Icons.description_outlined,
          title: 'Tax Information',
          onTap: () => soon('Tax Information'),
        ),
        const SizedBox(height: 8),
        _MgmtRow(
          icon: Icons.badge_outlined,
          title: 'Staff Management',
          onTap: () => soon('Staff Management'),
        ),
        const SizedBox(height: 8),
        _MgmtRow(
          icon: Icons.gavel_outlined,
          title: 'Terms of Service',
          onTap: () => soon('Terms of Service'),
        ),
      ],
    );
  }
}

class _MgmtRow extends StatelessWidget {
  const _MgmtRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(32),
      child: InkWell(
        borderRadius: BorderRadius.circular(32),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: _kIconWell,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: _kMeta),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    height: 24 / 16,
                    fontWeight: FontWeight.w600,
                    color: _kInk,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: _kChevron, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchToCustomerButton extends StatelessWidget {
  const _SwitchToCustomerButton();

  Future<void> _switch(BuildContext context) async {
    await Get.find<AppSessionService>().persistRole(AppRole.customer);
    Get.offAllNamed(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final loggedIn = Get.find<AuthController>().currentUser.value != null;
      if (!loggedIn) {
        return OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: _kGreen,
            side: BorderSide(color: _kGreen.withValues(alpha: 0.2)),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          onPressed: () => Get.toNamed(AppRoutes.login),
          child: Text(
            AppStrings.signIn,
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: _kGreen,
          side: BorderSide(color: _kGreen.withValues(alpha: 0.2)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        onPressed: () => _switch(context),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.swap_horiz_rounded, color: _kGreen, size: 20),
            const SizedBox(width: 12),
            Text(
              'Switch to Customer View',
              style: GoogleFonts.manrope(
                fontSize: 16,
                height: 24 / 16,
                fontWeight: FontWeight.w700,
                color: _kGreen,
              ),
            ),
          ],
        ),
      );
    });
  }
}

