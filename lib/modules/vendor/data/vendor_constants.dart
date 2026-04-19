/// Default store linked from test seed ([FirestoreTestSeed]) — partners without a
/// custom `users/{uid}.storeId` inherit this until you assign stores in Console.
const String kVendorDemoStoreId = 'store_demo_indiranagar';

/// Placeholder `storeId` for `listing_submissions` queries until partner context loads
/// (no documents should use this value).
const String kListingStreamPlaceholderStoreId = '__bhoomise_store_pending__';
