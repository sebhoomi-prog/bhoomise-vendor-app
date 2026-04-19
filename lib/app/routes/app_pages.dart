import 'package:get/get.dart';

import '../../apps/vendor/pages/partner_shell_page.dart';
import '../../apps/vendor/pages/vendor_add_cultivation_page.dart';
import '../../apps/vendor/pages/vendor_curated_collections_page.dart';
import '../../apps/vendor/pages/vendor_harvest_requests_page.dart';
import '../../features/auth/presentation/pages/otp_verification_page.dart';
import '../../features/auth/presentation/pages/phone_login_page.dart';
import '../../features/profile/presentation/controllers/profile_form_controller.dart';
import '../../features/profile/presentation/pages/profile_form_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../modules/vendor/data/vendor_store_service.dart';
import '../../modules/vendor/navigation/presentation/controllers/partner_shell_controller.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final routes = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const PhoneLoginPage(),
    ),
    GetPage(
      name: AppRoutes.otp,
      page: () => const OtpVerificationPage(),
    ),
    GetPage(
      name: AppRoutes.signupProfile,
      page: () => const ProfileFormPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => ProfileFormController(Get.find()), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.profileEdit,
      page: () => const ProfileFormPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => ProfileFormController(Get.find()), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.partnerShell,
      page: () => const PartnerShellPage(),
      binding: BindingsBuilder(() {
        final tab = Get.arguments is int ? (Get.arguments as int).clamp(0, 3) : 0;
        final shell = Get.isRegistered<PartnerShellController>()
            ? Get.find<PartnerShellController>()
            : Get.put(PartnerShellController());
        shell.setTab(tab);
        if (!Get.isRegistered<VendorStoreService>()) {
          Get.put(VendorStoreService(), permanent: true);
        }
      }),
    ),
    GetPage(
      name: AppRoutes.vendorAddCultivation,
      page: () => const VendorAddCultivationPage(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<VendorStoreService>()) {
          Get.put(VendorStoreService(), permanent: true);
        }
      }),
    ),
    GetPage(
      name: AppRoutes.vendorCuratedCollections,
      page: () => const VendorCuratedCollectionsPage(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<VendorStoreService>()) {
          Get.put(VendorStoreService(), permanent: true);
        }
      }),
    ),
    GetPage(
      name: AppRoutes.vendorHarvestRequests,
      page: () => const VendorHarvestRequestsPage(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<VendorStoreService>()) {
          Get.put(VendorStoreService(), permanent: true);
        }
      }),
    ),
  ];
}
