import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import '../../data/vendor_store_service.dart';

/// Live counts for vendor MARKET tab stats (inventory SKUs, non-terminal orders).
class VendorDashboardController extends GetxController {
  VendorDashboardController(this._svc);

  final VendorStoreService _svc;

  final RxInt inventorySkuCount = 0.obs;
  final RxInt activeOrdersCount = 0.obs;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _invSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordSub;

  @override
  void onInit() {
    super.onInit();
    _attachIfReady();
    ever<String?>(_svc.storeId, (_) => _attachIfReady());
  }

  void _attachIfReady() {
    final sid = _svc.storeId.value;
    if (sid != null && sid.isNotEmpty) {
      _attachStreams();
    }
  }

  void _attachStreams() {
    _invSub?.cancel();
    _ordSub?.cancel();
    _invSub = _svc.watchInventory().listen((snap) {
      inventorySkuCount.value = snap.docs.length;
    });
    _ordSub = _svc.watchOrders().listen((snap) {
      var n = 0;
      for (final d in snap.docs) {
        final st = d.data()['status'] as String? ?? '';
        if (st != 'delivered' && st != 'cancelled' && st != 'rejected') {
          n++;
        }
      }
      activeOrdersCount.value = n;
    });
  }

  @override
  void onClose() {
    _invSub?.cancel();
    _ordSub?.cancel();
    super.onClose();
  }
}
