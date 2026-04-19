import 'package:get/get.dart';

/// Drives the partner [IndexedStack] — stack order is
/// **0 Inventory · 1 Orders · 2 Insights · 3 Profile**.
///
/// Legacy route arguments (`0`–`3`) still use the old MARKET/SPORE/GARDEN/PROFILE mapping.
class PartnerShellController extends GetxController {
  final RxInt tabIndex = 0.obs;

  void setTab(int i) => tabIndex.value = i.clamp(0, 3);

  /// Maps launch args from older MARKET/SPORE/GARDEN/PROFILE indices.
  void applyLegacyLaunchArgument(dynamic arg) {
    final old = arg is int ? arg : null;
    if (old == null) return;
    const legacyToStack = <int, int>{
      0: 2,
      1: 0,
      2: 1,
      3: 3,
    };
    tabIndex.value = legacyToStack[old] ?? 0;
  }

  /// Bottom nav (Inventory / Orders / **Add** / Insights) highlight; **Add** is index 2 and
  /// does not correspond to a stack page. Profile stack → `-1` (no pill).
  int vendorBottomNavHighlightIndex() {
    switch (tabIndex.value) {
      case 0:
        return 0;
      case 1:
        return 1;
      case 2:
        return 3;
      case 3:
        return -1;
      default:
        return 0;
    }
  }
}
