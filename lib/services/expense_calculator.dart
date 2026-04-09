import '../models/expense.dart';

class ExpenseCalculator {
  // Convertir cualquier gasto a su equivalente mensual
  static double toMonthly(Expense expense) {
    switch (expense.frequency) {
      case 'diario':
        return expense.amount * 30;
      case 'semanal':
        return expense.amount * 4;
      case 'mensual':
        return expense.amount;
      case 'anual':
        return expense.amount / 12;
      case 'unico':
      default:
        return 0; // Los gastos únicos no se cuentan en promedios mensuales
    }
  }

  // Convertir a equivalente semanal
  static double toWeekly(Expense expense) {
    switch (expense.frequency) {
      case 'diario':
        return expense.amount * 7;
      case 'semanal':
        return expense.amount;
      case 'mensual':
        return expense.amount / 4;
      case 'anual':
        return expense.amount / 52;
      case 'unico':
      default:
        return 0;
    }
  }

  // Convertir a equivalente diario
  static double toDaily(Expense expense) {
    switch (expense.frequency) {
      case 'diario':
        return expense.amount;
      case 'semanal':
        return expense.amount / 7;
      case 'mensual':
        return expense.amount / 30;
      case 'anual':
        return expense.amount / 365;
      case 'unico':
      default:
        return 0;
    }
  }

  // Calcular total mensual de una lista de gastos
  static double calculateMonthlyTotal(List<Expense> expenses) {
    double total = 0;
    for (var expense in expenses) {
      total += toMonthly(expense);
    }
    // Agregar gastos únicos del mes actual
    final now = DateTime.now();
    for (var expense in expenses) {
      if (expense.frequency == 'unico' && 
          expense.date.month == now.month && 
          expense.date.year == now.year) {
        total += expense.amount;
      }
    }
    return total;
  }

  // Calcular total semanal
  static double calculateWeeklyTotal(List<Expense> expenses) {
    double total = 0;
    for (var expense in expenses) {
      total += toWeekly(expense);
    }
    return total;
  }

  // Calcular total diario
  static double calculateDailyTotal(List<Expense> expenses) {
    double total = 0;
    for (var expense in expenses) {
      total += toDaily(expense);
    }
    return total;
  }

  // Total real gastado (solo suma lo que realmente gastaste)
  static double calculateRealTotal(List<Expense> expenses) {
    return expenses.fold(0.0, (sum, expense) => sum + expense.amount);
  }

  // Gastos recurrentes mensuales (fijos)
  static double calculateRecurringMonthly(List<Expense> expenses) {
    return expenses
        .where((e) => e.frequency == 'mensual')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  // Gastos variables (diarios, semanales, únicos)
  static double calculateVariableExpenses(List<Expense> expenses) {
    double total = 0;
    for (var expense in expenses) {
      if (expense.frequency != 'mensual' && expense.frequency != 'anual') {
        total += expense.amount;
      }
    }
    return total;
  }
}