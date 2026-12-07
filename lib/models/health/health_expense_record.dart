class HealthExpenseRecord {
  final String id;
  final String petId;
  final double amount;
  final String currency;
  final DateTime date;
  final String category;
  final String notes;

  const HealthExpenseRecord({
    required this.id,
    required this.petId,
    required this.amount,
    this.currency = 'TRY',
    required this.date,
    required this.category,
    this.notes = '',
  });

  factory HealthExpenseRecord.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    return HealthExpenseRecord(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? '').toString(),
      amount: rawAmount is num
          ? rawAmount.toDouble()
          : double.tryParse(rawAmount?.toString().replaceAll(',', '.') ?? '') ??
                0,
      currency: (json['currency'] ?? 'TRY').toString(),
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      category: (json['category'] ?? 'Diğer').toString(),
      notes: (json['notes'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'amount': amount,
    'currency': currency,
    'date': date.toIso8601String(),
    'category': category,
    'notes': notes,
  };

  HealthExpenseRecord copyWith({
    String? id,
    String? petId,
    double? amount,
    String? currency,
    DateTime? date,
    String? category,
    String? notes,
  }) => HealthExpenseRecord(
    id: id ?? this.id,
    petId: petId ?? this.petId,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    date: date ?? this.date,
    category: category ?? this.category,
    notes: notes ?? this.notes,
  );
}

double monthlyHealthExpenseTotal(
  List<HealthExpenseRecord> expenses,
  DateTime month, {
  String currency = 'TRY',
}) {
  return expenses
      .where(
        (expense) =>
            expense.currency == currency &&
            expense.date.year == month.year &&
            expense.date.month == month.month,
      )
      .fold(0, (total, expense) => total + expense.amount);
}
