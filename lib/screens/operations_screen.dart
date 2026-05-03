import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../widgets/app_bottom_nav.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  final AppState _appState = AppState.instance;

  String _section = 'Операции';
  String _filterType = 'Все'; // Все, Доходы, Расходы

  double get _totalIncome => _appState.totalIncome();
  double get _totalExpense => _appState.totalExpense();
  double get _balance => _appState.balance();
  double get _totalPlanned => _appState.budgetPlan.values.fold(0, (sum, v) => sum + v);
  double get _totalSpentByBudget =>
      _appState.budgetPlan.keys.fold(0, (sum, c) => sum + _appState.spentByCategory(c));
  double get _remainingByBudget => _totalPlanned - _totalSpentByBudget;

  @override
  void initState() {
    super.initState();
    _appState.processDueSubscriptionCharges();
  }

  List<FinanceOperation> get _filteredTransactions {
    if (_filterType == 'Доходы') return _appState.operations.where((t) => t.isIncome).toList();
    if (_filterType == 'Расходы') return _appState.operations.where((t) => !t.isIncome).toList();
    return _appState.operations;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Операции'),
        backgroundColor: Colors.grey[850],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) => Column(
          children: [
            Container(
              color: Colors.grey[850],
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Операции', label: Text('Доходы/Расходы')),
                      ButtonSegment(value: 'План', label: Text('Бюджет')),
                    ],
                    selected: <String>{_section},
                    onSelectionChanged: (set) => setState(() => _section = set.first),
                  ),
                  const SizedBox(height: 12),
                  if (_section == 'Операции')
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStatCard('Доходы', _totalIncome, Colors.green),
                        _buildStatCard('Расходы', _totalExpense, Colors.red),
                        _buildStatCard('Баланс', _balance, const Color(0xFF6366F1)),
                      ],
                    )
                  else
                    Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatCard('План', _totalPlanned, Colors.white70),
                            _buildStatCard('Потрачено', _totalSpentByBudget, Colors.orange),
                            _buildStatCard('Осталось', _remainingByBudget, Colors.green),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: _totalPlanned <= 0
                              ? 0
                              : (_totalSpentByBudget / _totalPlanned).clamp(0.0, 1.0),
                          backgroundColor: Colors.grey[700],
                          color: _remainingByBudget >= 0 ? Colors.green : Colors.red,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (_section == 'Операции') ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Тип операции:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'Все', label: Text('Все')),
                          ButtonSegment(value: 'Доходы', label: Text('Доходы')),
                          ButtonSegment(value: 'Расходы', label: Text('Расходы')),
                        ],
                        selected: <String>{_filterType},
                        onSelectionChanged: (set) => setState(() => _filterType = set.first),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredTransactions.length,
                  itemBuilder: (context, index) {
                    final t = _filteredTransactions[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: t.isIncome ? Colors.green[100] : Colors.red[100],
                          child: Icon(
                            t.isIncome ? Icons.trending_up : Icons.trending_down,
                            color: t.isIncome ? Colors.green : Colors.red,
                          ),
                        ),
                        title: Text(
                          t.category,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(t.description),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${t.isIncome ? '+' : '-'} ${t.amount.toStringAsFixed(0)} ₽',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: t.isIncome ? Colors.green : Colors.red,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${t.date.day}.${t.date.month}.${t.date.year}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ] else ...[
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _appState.budgetPlan.length,
                  itemBuilder: (context, index) {
                    final entry = _appState.budgetPlan.entries.elementAt(index);
                    final spent = _appState.spentByCategory(entry.key);
                    final planned = entry.value;
                    final percent = planned <= 0 ? 0 : spent / planned;
                    final isOver = spent > planned;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  entry.key,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${spent.toStringAsFixed(0)} / ${planned.toStringAsFixed(0)} ₽',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: isOver ? Colors.red : Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: percent.clamp(0.0, 1.0).toDouble(),
                              backgroundColor: Colors.grey[200],
                              color: isOver ? Colors.red : const Color(0xFF6366F1),
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _section == 'Операции' ? _showAddTransactionDialog() : _showEditBudgetDialog(),
        backgroundColor: Colors.grey[850],
        child: Icon(_section == 'Операции' ? Icons.add : Icons.edit, color: Colors.white),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }

  Widget _buildStatCard(String title, double amount, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              '${amount.toStringAsFixed(0)} ₽',
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTransactionDialog() {
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isIncome = true;
    String category = _appState.incomeCategories.first;
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text('Добавить операцию'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('💰 Доход')),
                      ButtonSegment(value: false, label: Text('💸 Расход')),
                    ],
                    selected: {isIncome},
                    onSelectionChanged: (set) {
                      setStateDialog(() {
                        isIncome = set.first;
                        final categories = isIncome
                            ? _appState.incomeCategories
                            : _appState.expenseCategories;
                        category = categories.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Сумма', prefixText: '₽ '),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'Категория'),
                    items: (isIncome ? _appState.incomeCategories : _appState.expenseCategories)
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (v) => setStateDialog(() => category = v!),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _showAddCategoryDialog(
                        context: ctx,
                        isIncome: isIncome,
                        onCategoryAdded: (value) {
                          setStateDialog(() => category = value);
                        },
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить категорию'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: ctx,
                        locale: const Locale('ru', 'RU'),
                        initialDate: selectedDate,
                        firstDate: DateTime(2025),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) setStateDialog(() => selectedDate = date);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Дата'),
                      child: Text('${selectedDate.day}.${selectedDate.month}.${selectedDate.year}'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Описание'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
              TextButton(
                onPressed: () {
                  if (amountCtrl.text.isNotEmpty) {
                    _appState.addOperation(
                      FinanceOperation(
                        id: DateTime.now().toString(),
                        isIncome: isIncome,
                        amount: double.parse(amountCtrl.text),
                        category: category,
                        date: selectedDate,
                        description: descCtrl.text.isEmpty ? 'Без описания' : descCtrl.text,
                      ),
                    );
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Добавить'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditBudgetDialog() {
    final categories = _appState.budgetPlan.keys.toList();
    final controllers = categories
        .map((category) => TextEditingController(text: _appState.budgetPlan[category]!.toStringAsFixed(0)))
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Редактировать бюджет'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(categories.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: controllers[i],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: categories[i],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              for (int i = 0; i < categories.length; i++) {
                final parsed = double.tryParse(controllers[i].text);
                if (parsed != null && parsed > 0) {
                  _appState.updateBudgetPlan(categories[i], parsed);
                }
              }
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showAddCategoryDialog({
    required BuildContext context,
    required bool isIncome,
    required ValueChanged<String> onCategoryAdded,
  }) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isIncome ? 'Новая категория дохода' : 'Новая категория расхода'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Название категории',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              _appState.addFinanceCategory(isIncome: isIncome, category: value);
              onCategoryAdded(value);
              Navigator.pop(ctx);
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }
}