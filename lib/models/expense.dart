class Expense {
  final String id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  final String frequency; // 'unico', 'diario', 'semanal', 'mensual', 'anual'

  Expense({
    String? id,
    required this.title,
    required this.amount,
    required this.category,
    DateTime? date,
    this.frequency = 'unico',
  })  : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        date = date ?? DateTime.now();

  // Convertir a JSON para guardar
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'frequency': frequency,
    };
  }

  // Crear desde JSON al cargar
  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'],
      title: json['title'],
      amount: json['amount'],
      category: json['category'],
      date: DateTime.parse(json['date']),
      frequency: json['frequency'] ?? 'unico',
    );
  }
}