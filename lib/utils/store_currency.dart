import 'package:intl/intl.dart';

/// Pakistani Rupee — field prefix in amount inputs.
const storeCurrencyPrefix = 'Rs ';

/// Standard money display (paisa shown when non-zero).
final NumberFormat storeMoney = NumberFormat.currency(
  locale: 'en_PK',
  symbol: 'Rs',
  decimalDigits: 2,
);

/// Whole rupees for compact list labels.
final NumberFormat storeMoneyWhole = NumberFormat.currency(
  locale: 'en_PK',
  symbol: 'Rs',
  decimalDigits: 0,
);

/// Compact stock-worth style labels (e.g. Rs 1.2 M).
String formatStoreWorth(double amount) {
  if (amount < 1000) return storeMoneyWhole.format(amount);
  if (amount < 1000000) {
    return 'Rs ${(amount / 1000).toStringAsFixed(1)} K';
  }
  if (amount < 1000000000) {
    return 'Rs ${(amount / 1000000).toStringAsFixed(2)} M';
  }
  return 'Rs ${(amount / 1000000000).toStringAsFixed(2)} B';
}