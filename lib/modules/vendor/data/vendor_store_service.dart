import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get/get.dart';

import '../../../core/notifications/in_app_notifications.dart';
import 'customer_home_tile_image_upload.dart';
import 'vendor_constants.dart';

/// Partner / vendor Firestore access: listing submissions, store inventory, orders.
///
/// New mushroom listings go to [listing_submissions] with `approvalStatus: pending`
/// until an admin approves (see [AdminListingSubmissionsService]).
class VendorStoreService extends GetxService {
  VendorStoreService({
    FirebaseFirestore? db,
    FirebaseAuth? auth,
  })  : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  final RxnString storeId = RxnString();
  final RxBool ready = false.obs;

  CollectionReference<Map<String, dynamic>> _inventoryCol(String sid) =>
      _db.collection('stores').doc(sid).collection('inventory');

  /// Ensures Firestore `users/{uid}` has partner fields so inventory/order rules apply.
  Future<void> ensurePartnerStoreContext() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      ready.value = false;
      return;
    }
    final ref = _db.collection('users').doc(uid);
    final snap = await ref.get();
    final data = snap.data();
    var sid = data?['storeId'] as String?;
    if (sid == null || sid.isEmpty) {
      sid = kVendorDemoStoreId;
    }

    // Firestore rules use users/{uid}.role + storeId for partner paths.
    await ref.set(
      {
        'storeId': sid,
        'role': 'partner',
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    storeId.value = sid;
    ready.value = true;
  }

  /// Vendor uploads for admin review (not customer-visible until approved).
  Stream<QuerySnapshot<Map<String, dynamic>>> watchListingSubmissions() {
    final sid = storeId.value;
    // Placeholder query until [ensurePartnerStoreContext] sets [storeId] so
    // [StreamBuilder] still reaches `hasData` and can show an empty list.
    final effective =
        (sid == null || sid.isEmpty) ? kListingStreamPlaceholderStoreId : sid;
    return _db
        .collection('listing_submissions')
        .where('storeId', isEqualTo: effective)
        .snapshots();
  }

  /// Approved stock rows written by admin after approval.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchInventory() {
    final sid = storeId.value;
    if (sid == null) {
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
    return _inventoryCol(sid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOrders() {
    final sid = storeId.value;
    if (sid == null) {
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
    return _db
        .collection('orders')
        .where('storeId', isEqualTo: sid)
        .snapshots();
  }

  /// Queues a new mushroom listing for admin approval (does not publish to catalog).
  Future<void> saveListing({
    required String title,
    required String varietyLabel,
    required String description,
    required int priceMinor,
    required int stock,
    int? packTotalGrams,
    String? packagingKind,
  }) async {
    final sid = storeId.value;
    final uid = _auth.currentUser?.uid;
    if (sid == null || uid == null) {
      throw StateError('Store not ready — sign in as partner and retry.');
    }
    final subRef = _db.collection('listing_submissions').doc();
    final adminAlertRef =
        _db.collection(InAppNotifications.collection).doc();
    final batch = _db.batch();
    batch.set(subRef, {
      'storeId': sid,
      'submittedByUid': uid,
      'title': title,
      'varietyLabel': varietyLabel,
      'description': description,
      'priceMinor': priceMinor,
      'stock': stock,
      if (packTotalGrams != null) 'packTotalGrams': packTotalGrams,
      if (packagingKind != null && packagingKind.isNotEmpty)
        'packagingKind': packagingKind,
      'approvalStatus': 'pending',
      'submittedAt': FieldValue.serverTimestamp(),
    });
    batch.set(adminAlertRef, {
      'recipientUid': InAppNotifications.adminBroadcastRecipient,
      'title': 'New vendor listing',
      'body': '"$title" · store $sid — review in SPORE.',
      'kind': 'vendor_listing_submitted',
      'relatedId': subRef.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// Upload storefront hero image → Storage [`catalog/vendor/{uid}/…`] + `stores/{storeId}.storePhotoUrl`.
  Future<void> uploadStoreCoverPhoto({
    required Uint8List bytes,
    required String mimeTypeHint,
  }) async {
    final sid = storeId.value;
    final uid = _auth.currentUser?.uid;
    if (sid == null || uid == null) {
      throw StateError('Store not ready — sign in as partner and retry.');
    }
    final ct = CustomerHomeTileImageUploader.contentTypeForMime(mimeTypeHint);
    final ext = CustomerHomeTileImageUploader.extensionForMime(mimeTypeHint);
    final name =
        'store_cover_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final ref = FirebaseStorage.instance
        .ref()
        .child('catalog')
        .child('vendor')
        .child(uid)
        .child(name);
    await ref.putData(bytes, SettableMetadata(contentType: ct));
    final url = await ref.getDownloadURL();
    await _db.collection('stores').doc(sid).set(
      {
        'storePhotoUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Fetches a single submission (must be readable by this partner).
  Future<Map<String, dynamic>?> fetchListingSubmission(String submissionId) async {
    final snap =
        await _db.collection('listing_submissions').doc(submissionId).get();
    return snap.data();
  }

  /// Updates a pending listing created by this vendor (see Firestore rules).
  Future<void> updateListingSubmission({
    required String submissionId,
    required String title,
    required String varietyLabel,
    required String description,
    required int priceMinor,
    required int stock,
    int? packTotalGrams,
    String? packagingKind,
  }) async {
    final sid = storeId.value;
    final uid = _auth.currentUser?.uid;
    if (sid == null || uid == null) {
      throw StateError('Store not ready — sign in as partner and retry.');
    }
    await _db.collection('listing_submissions').doc(submissionId).update({
      'title': title,
      'varietyLabel': varietyLabel,
      'description': description,
      'priceMinor': priceMinor,
      'stock': stock,
      if (packTotalGrams != null) 'packTotalGrams': packTotalGrams,
      if (packagingKind != null && packagingKind.isNotEmpty)
        'packagingKind': packagingKind,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    await _db.collection('orders').doc(orderId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
