import 'package:intl/intl.dart';

/// Converts Firebase's `Map<Object?, Object?>` into a clean
/// `Map<String, dynamic>` (recursively).
Map<String, dynamic> asMap(Object? value) {
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), _deep(v)));
  }
  return <String, dynamic>{};
}

dynamic _deep(dynamic v) {
  if (v is Map) return asMap(v);
  if (v is List) return v.map(_deep).toList();
  return v;
}

double toDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? fallback;
}

int toInt(Object? v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? fallback;
}

String toStr(Object? v, [String fallback = '']) {
  if (v == null) return fallback;
  return v.toString();
}

final NumberFormat _moneyFormat = NumberFormat('#,##0', 'en_US');

/// "Rs. 12,500"
String money(num value) => 'Rs. ${_moneyFormat.format(value.round())}';

/// Formats a millisecond timestamp.
String formatDate(int millis, {bool withTime = true}) {
  if (millis <= 0) return '-';
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  return DateFormat(withTime ? 'dd MMM yyyy, hh:mm a' : 'dd MMM yyyy').format(d);
}

/// Friendly order number, e.g. "SHP-AB12CD34".
String shortOrderId(String id) {
  final tail = id.length > 8 ? id.substring(id.length - 8) : id;
  return 'SHP-${tail.toUpperCase()}';
}

String capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
