import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'screens/add_expense_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/predictions_screen.dart';
import 'models/expense.dart';
import 'services/expense_storage.dart';
import 'services/export_service.dart';
import 'services/expense_calculator.dart';

void main() {
  runApp(const FinanceApp());
}

class FinanceApp extends StatefulWidget {
  const FinanceApp({super.key});

  @override
  State<FinanceApp> createState() => _FinanceAppState();
}

class _FinanceAppState extends State<FinanceApp> {
  bool _isDarkMode = false;

  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestor Financiero',
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: HomeScreen(onToggleTheme: _toggleTheme, isDarkMode: _isDarkMode),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;
  
  const HomeScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Expense> _expenses = [];
  bool _isLoading = true;
  
  // Filtros
  String _searchQuery = '';
  String? _selectedCategory;
  DateTimeRange? _dateRange;

  static const Map<String, IconData> _categoryIcons = {
    'Comida': Icons.restaurant,
    'Transporte': Icons.directions_bus,
    'Entretenimiento': Icons.movie,
    'Salud': Icons.local_hospital,
    'Educación': Icons.school,
    'Hogar': Icons.home,
    'Ropa': Icons.shopping_bag,
    'Otros': Icons.more_horiz,
  };

  static const Map<String, Color> _categoryColors = {
    'Comida': Colors.orange,
    'Transporte': Colors.blue,
    'Entretenimiento': Colors.purple,
    'Salud': Colors.red,
    'Educación': Colors.green,
    'Hogar': Colors.brown,
    'Ropa': Colors.pink,
    'Otros': Colors.grey,
  };

  static const Map<String, String> _frequencyLabels = {
    'unico': 'Único',
    'diario': 'Diario',
    'semanal': 'Semanal',
    'mensual': 'Mensual',
    'anual': 'Anual',
  };

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    final expenses = await ExpenseStorage.loadExpenses();
    setState(() {
      _expenses = expenses;
      _isLoading = false;
    });
  }

  Future<void> _addExpense(Expense expense) async {
    setState(() {
      _expenses.add(expense);
    });
    await ExpenseStorage.saveExpenses(_expenses);
  }

  Future<void> _deleteExpense(String id) async {
    setState(() {
      _expenses.removeWhere((e) => e.id == id);
    });
    await ExpenseStorage.saveExpenses(_expenses);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gasto eliminado'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  double get _totalExpenses {
    return ExpenseCalculator.calculateRealTotal(_filteredExpenses);
  }

  double get _monthlyEstimate {
    return ExpenseCalculator.calculateMonthlyTotal(_filteredExpenses);
  }

  List<Expense> get _filteredExpenses {
    return _expenses.where((expense) {
      // Filtro de búsqueda
      final matchesSearch = _searchQuery.isEmpty ||
          expense.title.toLowerCase().contains(_searchQuery.toLowerCase());

      // Filtro de categoría
      final matchesCategory = _selectedCategory == null ||
          expense.category == _selectedCategory;

      // Filtro de fecha
      final matchesDate = _dateRange == null ||
          (expense.date.isAfter(_dateRange!.start.subtract(const Duration(days: 1))) &&
              expense.date.isBefore(_dateRange!.end.add(const Duration(days: 1))));

      return matchesSearch && matchesCategory && matchesDate;
    }).toList();
  }

  bool get _hasActiveFilters {
    return _searchQuery.isNotEmpty || 
           _selectedCategory != null || 
           _dateRange != null;
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _selectedCategory = null;
      _dateRange = null;
    });
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateRange,
    );
    if (picked != null) {
      setState(() {
        _dateRange = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Gastos'),
        elevation: 2,
        actions: [
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: widget.isDarkMode ? 'Modo claro' : 'Modo oscuro',
            onPressed: widget.onToggleTheme,
          ),
          if (_expenses.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: 'Más opciones',
              onSelected: (value) async {
                switch (value) {
                  case 'predictions':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PredictionsScreen(expenses: _expenses),
                      ),
                    );
                    break;
                  case 'statistics':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => StatisticsScreen(expenses: _expenses),
                      ),
                    );
                    break;
                  case 'export_pdf':
                    try {
                      await ExportService.downloadPDF(_expenses);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('PDF generado exitosamente'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al generar PDF: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                    break;
                  case 'print':
                    try {
                      await ExportService.printPDF(_expenses);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al imprimir: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                    break;
                  case 'delete_all':
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Eliminar todos'),
                        content: const Text('¿Estás seguro de eliminar todos los gastos?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancelar'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                            child: const Text('Eliminar'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      setState(() {
                        _expenses.clear();
                      });
                      await ExpenseStorage.clearExpenses();
                    }
                    break;
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'predictions',
                  child: Row(
                    children: [
                      Icon(Icons.psychology),
                      SizedBox(width: 12),
                      Text('Predicciones IA'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'statistics',
                  child: Row(
                    children: [
                      Icon(Icons.bar_chart),
                      SizedBox(width: 12),
                      Text('Estadísticas'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'export_pdf',
                  child: Row(
                    children: [
                      Icon(Icons.picture_as_pdf),
                      SizedBox(width: 12),
                      Text('Exportar a PDF'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'print',
                  child: Row(
                    children: [
                      Icon(Icons.print),
                      SizedBox(width: 12),
                      Text('Imprimir reporte'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'delete_all',
                  child: Row(
                    children: [
                      Icon(Icons.delete_sweep, color: Colors.red),
                      SizedBox(width: 12),
                      Text('Eliminar todos', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Barra de búsqueda y filtros
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Barra de búsqueda
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Buscar gastos...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      // Filtros
                      Row(
                        children: [
                          // Filtro de categoría
                          Expanded(
                            child: PopupMenuButton<String>(
                              tooltip: 'Filtrar por categoría',
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: _selectedCategory != null
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.grey,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _selectedCategory != null
                                          ? _categoryIcons[_selectedCategory]
                                          : Icons.category,
                                      size: 20,
                                      color: _selectedCategory != null
                                          ? _categoryColors[_selectedCategory]
                                          : null,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _selectedCategory ?? 'Categoría',
                                        style: TextStyle(
                                          fontWeight: _selectedCategory != null
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: _selectedCategory != null
                                              ? _categoryColors[_selectedCategory]
                                              : null,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              itemBuilder: (context) {
                                return [
                                  const PopupMenuItem(
                                    value: null,
                                    child: Text('Todas las categorías'),
                                  ),
                                  ..._categoryIcons.keys.map((category) {
                                    return PopupMenuItem(
                                      value: category,
                                      child: Row(
                                        children: [
                                          Icon(
                                            _categoryIcons[category],
                                            size: 20,
                                            color: _categoryColors[category],
                                          ),
                                          const SizedBox(width: 8),
                                          Text(category),
                                        ],
                                      ),
                                    );
                                  }),
                                ];
                              },
                              onSelected: (value) {
                                setState(() {
                                  _selectedCategory = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Filtro de fecha
                          Expanded(
                            child: InkWell(
                              onTap: _selectDateRange,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: _dateRange != null
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.grey,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.date_range,
                                      size: 20,
                                      color: _dateRange != null
                                          ? Theme.of(context).colorScheme.primary
                                          : null,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _dateRange != null
                                            ? '${DateFormat('dd/MM').format(_dateRange!.start)} - ${DateFormat('dd/MM').format(_dateRange!.end)}'
                                            : 'Fecha',
                                        style: TextStyle(
                                          fontWeight: _dateRange != null
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: _dateRange != null
                                              ? Theme.of(context).colorScheme.primary
                                              : null,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Botón limpiar filtros
                          if (_hasActiveFilters)
                            IconButton(
                              icon: const Icon(Icons.filter_alt_off),
                              tooltip: 'Limpiar filtros',
                              onPressed: _clearFilters,
                              color: Theme.of(context).colorScheme.error,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Card de resumen
                if (_filteredExpenses.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context).colorScheme.secondary,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Total gastado',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'S/ ${_totalExpenses.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_filteredExpenses.length} ${_filteredExpenses.length == 1 ? 'gasto' : 'gastos'}${_hasActiveFilters ? ' (filtrados)' : ' registrados'}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Estimado mensual: S/ ${_monthlyEstimate.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Lista de gastos
                Expanded(
                  child: _filteredExpenses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _hasActiveFilters ? Icons.search_off : Icons.receipt_long,
                                size: 80,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _hasActiveFilters
                                    ? 'No hay gastos que coincidan'
                                    : 'Aún no hay gastos registrados',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _hasActiveFilters
                                    ? 'Intenta con otros filtros'
                                    : 'Presiona el botón + para agregar uno',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _filteredExpenses.length,
                          itemBuilder: (context, index) {
                            final expense = _filteredExpenses[_filteredExpenses.length - 1 - index];
                            final categoryColor = _categoryColors[expense.category] ?? Colors.grey;
                            
                            return TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 300),
                              tween: Tween(begin: 0.0, end: 1.0),
                              builder: (context, value, child) {
                                return Transform.scale(
                                  scale: value,
                                  child: Opacity(
                                    opacity: value,
                                    child: child,
                                  ),
                                );
                              },
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: categoryColor.withOpacity(0.3),
                                    width: 2,
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: categoryColor.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      _categoryIcons[expense.category] ?? Icons.more_horiz,
                                      color: categoryColor,
                                    ),
                                  ),
                                  title: Text(
                                    expense.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${expense.category} • ${DateFormat('dd/MM/yyyy').format(expense.date)}',
                                      ),
                                      if (expense.frequency != 'unico')
                                        Container(
                                          margin: const EdgeInsets.only(top: 4),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: categoryColor.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '🔄 ${_frequencyLabels[expense.frequency]}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: categoryColor,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'S/ ${expense.amount.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: categoryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  onLongPress: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Eliminar gasto'),
                                        content: Text('¿Eliminar "${expense.title}"?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, false),
                                            child: const Text('Cancelar'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, true),
                                            style: TextButton.styleFrom(
                                              foregroundColor: Colors.red,
                                            ),
                                            child: const Text('Eliminar'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      _deleteExpense(expense.id);
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final Expense? result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddExpenseScreen(),
            ),
          );

          if (result != null) {
            _addExpense(result);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Agregar Gasto'),
      ),
    );
  }
}