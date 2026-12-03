import '../services/money.dart';

class Delivery {
  const Delivery({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.line1,
    required this.area,
    this.landmark,
    required this.items,
    required this.amountPence,
    required this.cashDuePence,
    required this.paymentMode,
    required this.status,
    required this.scheduledAt,
    this.notes = '',
  });

  final int id;
  final String customerName;
  final String phone;
  final String line1;
  final String area;
  final String? landmark;
  final int items;
  final int amountPence;
  final int cashDuePence;
  final String paymentMode; // 'cash' or 'paid'
  final String status; // 'assigned', 'out' or 'delivered'
  final DateTime scheduledAt;
  final String notes;

  bool get isCash => paymentMode == 'cash';
  bool get isDelivered => status == 'delivered';

  /// Throws FormatException if the row cannot be trusted (for example an
  /// amount we cannot read). The caller skips that one row and says so; one bad
  /// row must never blank the whole list.
  factory Delivery.fromJson(Map<String, dynamic> j) {
    final amount = parsePence(j['amount']);
    if (amount == null) {
      throw FormatException('Unreadable amount: ${j['amount']}');
    }
    final mode = j['paymentMode'];
    if (mode != 'cash' && mode != 'paid') {
      throw FormatException('Unknown payment mode: $mode');
    }
    final addr = (j['address'] as Map?) ?? const {};
    return Delivery(
      id: (j['id'] as num).toInt(),
      customerName: (j['customerName'] ?? '') as String,
      phone: (j['phone'] ?? '') as String,
      line1: (addr['line1'] ?? '') as String,
      area: (addr['area'] ?? '') as String,
      landmark: addr['landmark'] as String?,
      items: ((j['items'] ?? 0) as num).toInt(),
      amountPence: amount,
      cashDuePence: parsePence(j['cashDue']) ?? (mode == 'cash' ? amount : 0),
      paymentMode: mode as String,
      status: (j['status'] ?? 'assigned') as String,
      scheduledAt: DateTime.parse(j['scheduledAt'] as String),
      notes: (j['notes'] ?? '') as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Delivery &&
          other.id == id &&
          other.customerName == customerName &&
          other.phone == phone &&
          other.line1 == line1 &&
          other.area == area &&
          other.landmark == landmark &&
          other.items == items &&
          other.amountPence == amountPence &&
          other.cashDuePence == cashDuePence &&
          other.paymentMode == paymentMode &&
          other.status == status &&
          other.scheduledAt == scheduledAt &&
          other.notes == notes;

  @override
  int get hashCode => Object.hash(id, customerName, phone, line1, area, landmark,
      items, amountPence, cashDuePence, paymentMode, status, scheduledAt, notes);

  Delivery copyWith({String? status, int? cashDuePence, String? notes}) =>
      Delivery(
        id: id,
        customerName: customerName,
        phone: phone,
        line1: line1,
        area: area,
        landmark: landmark,
        items: items,
        amountPence: amountPence,
        cashDuePence: cashDuePence ?? this.cashDuePence,
        paymentMode: paymentMode,
        status: status ?? this.status,
        scheduledAt: scheduledAt,
        notes: notes ?? this.notes,
      );
}