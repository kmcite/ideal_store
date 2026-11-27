/// On-device collections persisted by [SharedDatabase].
/// [Collection.name] is the storage key, so enum order/names must stay stable.
enum Collection { products, customers, orders, bulks, payments }

/// Preference keys in [SharedDatabase] — [key] is the stable storage id.
enum Preference {
  storeProfile('idealstore.store_profile');

  const Preference(this.key);

  final String key;
}