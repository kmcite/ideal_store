import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models.dart';
import '../../utils/store_currency.dart';
final _when = DateFormat.yMMMd().add_jm();

Future<void> shareSaleReceipt(StoreOrder order, StoreProfile profile) async {
  final buf = StringBuffer()
    ..writeln(profile.storeName)
    ..writeln(
      '${profile.city.displayName} · ${_when.format(DateTime.fromMillisecondsSinceEpoch(order.createdAt))}',
    )
    ..writeln()
    ..writeln(
      order.isCashSale ? 'Cash sale' : 'Account: ${order.customerName ?? ""}',
    )
    ..writeln('—' * 24);
  for (final line in order.lines) {
    buf.writeln(
      '${line.quantity}× ${line.productName} @ ${storeMoney.format(line.unitPrice)}',
    );
  }
  buf
    ..writeln('—' * 24)
    ..writeln('Total: ${storeMoney.format(order.total)}');
  await SharePlus.instance.share(ShareParams(text: buf.toString()));
}

Future<void> shareClientAccount({
  required Customer customer,
  required StoreProfile profile,
  required double balance,
  required List<StoreOrder> orders,
  required List<CustomerPayment> payments,
}) async {
  final buf = StringBuffer()
    ..writeln(profile.storeName)
    ..writeln('Account: ${customer.name}')
    ..writeln('Balance due: ${storeMoney.format(balance)}')
    ..writeln();
  if (orders.isNotEmpty) {
    buf.writeln('Charges:');
    for (final o in orders.take(12)) {
      buf.writeln(
        '  ${_when.format(DateTime.fromMillisecondsSinceEpoch(o.createdAt))}  ${storeMoney.format(o.total)}',
      );
    }
  }
  if (payments.isNotEmpty) {
    buf.writeln('Payments:');
    for (final p in payments.take(12)) {
      buf.writeln(
        '  ${_when.format(DateTime.fromMillisecondsSinceEpoch(p.createdAt))}  ${storeMoney.format(p.amount)}',
      );
    }
  }
  await SharePlus.instance.share(ShareParams(text: buf.toString()));
}
