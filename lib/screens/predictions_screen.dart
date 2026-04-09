import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../services/expense_calculator.dart';

class PredictionsScreen extends StatelessWidget {
  final List<Expense> expenses;

  const PredictionsScreen({super.key, required this.expenses});

  // Calcular promedio diario
  double get _dailyAverage {
    return ExpenseCalculator.calculateDailyTotal(expenses);
  }

  // Calcular promedio semanal
  double get _weeklyAverage {
    return ExpenseCalculator.calculateWeeklyTotal(expenses);
  }

  // Calcular promedio mensual
  double get _monthlyAverage {
    return ExpenseCalculator.calculateMonthlyTotal(expenses);
  }

  // Total de gastos reales
  double get _totalExpenses {
    return ExpenseCalculator.calculateRealTotal(expenses);
  }

  // Gastos fijos mensuales
  double get _fixedMonthly {
    return ExpenseCalculator.calculateRecurringMonthly(expenses);
  }

  // Predicción del próximo mes
  double get _nextMonthPrediction {
    if (expenses.isEmpty) return 0;
    
    // Obtener gastos de los últimos 3 meses
    final now = DateTime.now();
    final threeMonthsAgo = DateTime(now.year, now.month - 3, now.day);
    final recentExpenses = expenses.where((e) => e.date.isAfter(threeMonthsAgo)).toList();
    
    if (recentExpenses.isEmpty) return _monthlyAverage;
    
    // Calcular tendencia (si está aumentando o disminuyendo)
    final firstHalf = recentExpenses.where((e) => 
      e.date.isBefore(DateTime(now.year, now.month - 1, now.day))
    ).fold(0.0, (sum, e) => sum + e.amount);
    
    final secondHalf = recentExpenses.where((e) => 
      e.date.isAfter(DateTime(now.year, now.month - 2, now.day))
    ).fold(0.0, (sum, e) => sum + e.amount);
    
    // Si está aumentando, predecir un poco más alto
    if (secondHalf > firstHalf) {
      return _monthlyAverage * 1.1; // 10% más
    } else if (secondHalf < firstHalf * 0.8) {
      return _monthlyAverage * 0.9; // 10% menos
    }
    
    return _monthlyAverage;
  }

  // Categoría con más gastos
  Map<String, double> get _categoryTotals {
    Map<String, double> totals = {};
    for (var expense in expenses) {
      totals[expense.category] = (totals[expense.category] ?? 0) + expense.amount;
    }
    return totals;
  }

  String get _topCategory {
    if (_categoryTotals.isEmpty) return 'N/A';
    return _categoryTotals.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  // Análisis de tendencia
  String get _trendAnalysis {
    if (expenses.length < 10) {
      return 'Necesitas más gastos registrados para un análisis preciso.';
    }

    final now = DateTime.now();
    final lastMonth = expenses.where((e) => 
      e.date.isAfter(DateTime(now.year, now.month - 1, now.day))
    ).fold(0.0, (sum, e) => sum + e.amount);

    final previousMonth = expenses.where((e) => 
      e.date.isAfter(DateTime(now.year, now.month - 2, now.day)) &&
      e.date.isBefore(DateTime(now.year, now.month - 1, now.day))
    ).fold(0.0, (sum, e) => sum + e.amount);

    if (previousMonth == 0) {
      return 'Gastas S/ ${lastMonth.toStringAsFixed(2)} en el último mes.';
    }

    final change = ((lastMonth - previousMonth) / previousMonth * 100);
    
    if (change > 20) {
      return '⚠️ Tus gastos aumentaron ${change.toStringAsFixed(1)}% este mes. Considera revisar tus gastos en $_topCategory.';
    } else if (change > 0) {
      return '📈 Tus gastos aumentaron ${change.toStringAsFixed(1)}% este mes.';
    } else if (change < -20) {
      return '🎉 ¡Excelente! Redujiste tus gastos en ${(-change).toStringAsFixed(1)}% este mes.';
    } else {
      return '📉 Tus gastos disminuyeron ${(-change).toStringAsFixed(1)}% este mes.';
    }
  }

  // Recomendaciones
  List<String> get _recommendations {
    List<String> tips = [];

    if (expenses.isEmpty) {
      return ['Comienza a registrar tus gastos para obtener recomendaciones personalizadas.'];
    }

    // Recomendación por categoría más gastada
    final topCategoryAmount = _categoryTotals[_topCategory] ?? 0;
    final percentage = (topCategoryAmount / _totalExpenses * 100);
    
    if (percentage > 40) {
      tips.add('El ${percentage.toStringAsFixed(0)}% de tus gastos son en $_topCategory. Considera reducir en esta categoría.');
    }

    // Recomendación por frecuencia
    if (_dailyAverage > 50) {
      tips.add('Gastas un promedio de S/ ${_dailyAverage.toStringAsFixed(2)} al día. Intenta establecer un presupuesto diario.');
    }

    // Recomendación por predicción
    if (_nextMonthPrediction > _monthlyAverage * 1.15) {
      tips.add('Tu gasto está en tendencia alcista. Se predice S/ ${_nextMonthPrediction.toStringAsFixed(2)} para el próximo mes.');
    }

    // Consejo general
    tips.add('Revisa tus gastos semanalmente para mantener el control de tu presupuesto.');

    return tips;
  }

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Predicciones'),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.psychology, size: 80, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No hay datos suficientes',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
              SizedBox(height: 8),
              Text(
                'Agrega gastos para ver predicciones',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Predicciones IA'),
        elevation: 2,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Promedios
          const Text(
            'Tus promedios',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Diario',
                  'S/ ${_dailyAverage.toStringAsFixed(2)}',
                  Icons.today,
                  Colors.blue,
                  context,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricCard(
                  'Semanal',
                  'S/ ${_weeklyAverage.toStringAsFixed(2)}',
                  Icons.calendar_view_week,
                  Colors.green,
                  context,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildMetricCard(
            'Mensual',
            'S/ ${_monthlyAverage.toStringAsFixed(2)}',
            Icons.calendar_month,
            Colors.orange,
            context,
          ),

          const SizedBox(height: 32),

          // Predicción
          const Text(
            'Predicción del próximo mes',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.purple.shade400,
                    Colors.purple.shade600,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.auto_graph,
                    size: 48,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gasto estimado',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'S/ ${_nextMonthPrediction.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'en el próximo mes',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Análisis de tendencia
          const Text(
            'Análisis de tendencia',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.insights,
                      color: Theme.of(context).colorScheme.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      _trendAnalysis,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Recomendaciones
          const Text(
            'Recomendaciones personalizadas',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._recommendations.asMap().entries.map((entry) {
            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.amber.shade100,
                  child: Icon(
                    Icons.lightbulb,
                    color: Colors.amber.shade700,
                  ),
                ),
                title: Text(entry.value),
              ),
            );
          }),

          const SizedBox(height: 32),

          // Presupuesto sugerido
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.teal.shade400,
                    Colors.teal.shade600,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.savings,
                    size: 48,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Presupuesto sugerido',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'S/ ${(_monthlyAverage * 0.9).toStringAsFixed(2)}/mes',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ahorra un 10% reduciendo gastos innecesarios',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
    BuildContext context,
  ) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, color: color, size: 36),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}