import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../app/routes/app_routes.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../../../core/widgets/bhoomise_role_bottom_nav.dart';
import '../../../data/vendor_store_service.dart';
import '../../../presentation/controllers/vendor_dashboard_controller.dart';
import '../controllers/partner_shell_controller.dart';
import 'partner_account_page.dart';
import '../../../presentation/pages/vendor_curated_collections_page.dart';
import '../../../presentation/pages/vendor_harvest_requests_page.dart';
import '../../../presentation/pages/vendor_store_dashboard_page.dart';

/// Vendor shell: **Inventory · Orders · Add (route) · Insights**, plus Profile as a stack page (avatar).
///
/// Pass legacy `int` tab (0–3) via [Get.arguments]: `0` MARKET, `1` SPORE, `2` GARDEN, `3` PROFILE.
class PartnerShellPage extends StatefulWidget {
  const PartnerShellPage({super.key});

  @override
  State<PartnerShellPage> createState() => _PartnerShellPageState();
}

class _PartnerShellPageState extends State<PartnerShellPage> {
  static const _items = <BhoomiseBottomNavItem>[
    BhoomiseBottomNavItem(icon: Icons.inventory_2_outlined, label: 'Inventory'),
    BhoomiseBottomNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
    BhoomiseBottomNavItem(icon: Icons.add_rounded, label: 'Add'),
    BhoomiseBottomNavItem(icon: Icons.insights_outlined, label: 'Insights'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<PartnerShellController>()) {
        Get.find<PartnerShellController>().applyLegacyLaunchArgument(Get.arguments);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!Get.isRegistered<VendorStoreService>()) return;
      final vs = Get.find<VendorStoreService>();
      await vs.ensurePartnerStoreContext();
      if (!mounted) return;
      if (!Get.isRegistered<VendorDashboardController>()) {
        Get.put(VendorDashboardController(vs), permanent: false);
      }
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<PartnerShellController>();
    return Obx(
      () => Scaffold(
        backgroundColor: DesignTokens.figmaHeaderFrostTint,
        body: IndexedStack(
          index: shell.tabIndex.value,
          sizing: StackFit.expand,
          children: const [
            SizedBox.expand(child: VendorCuratedCollectionsPage()),
            SizedBox.expand(child: VendorHarvestRequestsPage()),
            SizedBox.expand(child: VendorStoreDashboardPage()),
            SizedBox.expand(child: PartnerAccountPage()),
          ],
        ),
        bottomNavigationBar: BhoomiseRoleBottomNav(
          currentIndex: shell.vendorBottomNavHighlightIndex(),
          onTap: (i) {
            FocusManager.instance.primaryFocus?.unfocus();
            if (i == 2) {
              Get.toNamed(AppRoutes.vendorAddCultivation);
              return;
            }
            if (i == 0) shell.setTab(0);
            if (i == 1) shell.setTab(1);
            if (i == 3) shell.setTab(2);
          },
          items: _items,
          partnerFigmaStyle: true,
          vendorHarvestMintNav: true,
        ),
      ),
    );
  }
}
