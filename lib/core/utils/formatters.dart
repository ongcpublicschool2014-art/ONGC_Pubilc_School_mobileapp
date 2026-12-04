import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A new UUID v4: the `client_uuid` every offline write carries, so the
/// server can tell a retry from a new record.
String newClientUuid() => _uuid.v4();

/// "7:05 AM" in the phone's time.
String fmtTime(DateTime? t) => t == null ? '-' : DateFormat('h:mm a').format(t.toLocal());

/// "30-11-2026".
String fmtDate(DateTime? d) => d == null ? '-' : DateFormat('dd-MM-yyyy').format(d);

/// "Mon, 30 Nov".
String fmtDay(DateTime d) => DateFormat('EEE, d MMM').format(d);

/// "2026-11-30", the date the server takes.
String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// "30-11-2026 7:05 AM".
String fmtDateTime(DateTime? t) => t == null ? '-' : DateFormat('dd-MM-yyyy h:mm a').format(t.toLocal());

DateTime? parseTime(Object? v) => v == null ? null : DateTime.tryParse('$v');

/// "12345.6" -> "12,345.6" (Indian grouping is not needed for km; a plain
/// thousands comma reads well), whole numbers without ".0".
String fmtKm(double? km) {
  if (km == null) return '-';
  final whole = km == km.roundToDouble();
  final s = whole ? km.toStringAsFixed(0) : km.toStringAsFixed(1);
  final parts = s.split('.');
  final digits = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return parts.length > 1 ? '$digits.${parts[1]}' : digits;
}

/// "₹1,250" / "₹1,250.50", in the Indian way of grouping.
String fmtRupees(double v) {
  final whole = v == v.roundToDouble();
  final s = whole ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  final parts = s.split('.');
  var n = parts[0];
  if (n.length > 3) {
    final last3 = n.substring(n.length - 3);
    final rest = n.substring(0, n.length - 3).replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (_) => ',');
    n = '$rest,$last3';
  }
  return '₹${parts.length > 1 ? '$n.${parts[1]}' : n}';
}

int? asInt(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

String asText(Object? v) => v == null ? '' : '$v'.trim();
