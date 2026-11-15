import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/di/app_providers.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_support.dart';
import '../../../core/errors/app_error_codes.dart';
import '../../../core/services/sales/lak_amount_field.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../providers/auth/auth_notifier.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/expenses/expenses_notifier.dart';
import '../../providers/expenses/expenses_state.dart';
import '../../providers/technician/technician_notifier.dart';
import '../../widgets/app_date_range_filter.dart';
import '../../widgets/app_empty_state.dart';

class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authNotifierProvider.select((s) => s.session));
    final denyCode = session == null
        ? null
        : ref.watch(billingLocalGuardProvider).denyReason(session);
    final s = ref.watch(appStringsProvider);
    if (denyCode != null) {
      final err = AppErrors.byCode(denyCode) ?? AppErrors.subscriptionExpired;
      return Scaffold(
        appBar: AppBar(title: Text(s.expensesTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppErrors.warningOf(err),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSizes.paddingSmall),
                Text(
                  denyCode == AppErrors.billingClockTamper.code
                      ? err.meaning
                      : s.contactAdmin(AppSupport.contactDisplay(session?.supportWhatsapp)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final state = ref.watch(expensesNotifierProvider);
    final notifier = ref.read(expensesNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.expensesTitle),
        actions: [
          TextButton(
            onPressed: () => context.push(AppRoutes.settlement),
            child: Text(s.settlementTitle),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isSaving
            ? null
            : () async {
                final request = await CreateExpenseDialog.show(context);
                if (request == null || !context.mounted) {
                  return;
                }

                await notifier.create(
                  date: request.date,
                  type: request.type,
                  category: request.category,
                  amount: request.amount,
                  paymentMethod: request.paymentMethod,
                  note: request.note,
                );
              },
        icon: const Icon(Icons.add),
        label: Text(s.addExpense),
      ),
      body: Column(
        children: [
          const SizedBox(height: AppSizes.paddingSmall),
          AppDateRangeFilter(
            preset: state.filterPreset,
            rangeStart: state.rangeStart,
            rangeEndExclusive: state.rangeEndExclusive,
            onPresetSelected: (preset) {
              if (preset == AppDateFilterPreset.custom) {
                return;
              }
              notifier.applyPreset(preset);
            },
            onPickCustomRange: () async {
              final picked = await showAppDateRangePicker(
                context,
                initialStart: state.rangeStart,
                initialEndInclusive: state.rangeEndExclusive?.subtract(const Duration(days: 1)),
              );
              if (picked == null) {
                return;
              }
              await notifier.applyCustomRange(picked.start, picked.end);
            },
          ),
          Expanded(
            child: _ExpensesBody(
              state: state,
              onRefresh: notifier.load,
              onLoadMore: notifier.loadMore,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpensesBody extends ConsumerWidget {
  final ExpensesState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLoadMore;

  const _ExpensesBody({
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    if (state.isLoading && state.expenses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        if (state.isSaving || state.isSyncing || state.isLoadingMore) const LinearProgressIndicator(),
        if (state.error != null) _ErrorBanner(message: state.error!),
        _ExpenseSummary(total: state.summaryTotal, count: state.summaryCount),
        Expanded(
          child: state.expenses.isEmpty
              ? AppEmptyState(
                  icon: Icons.payments_outlined,
                  title: s.noExpenses,
                  message: state.error ?? s.noExpensesFilter,
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.pixels >= notification.metrics.maxScrollExtent - 200) {
                      onLoadMore();
                    }
                    return false;
                  },
                  child: RefreshIndicator(
                    onRefresh: onRefresh,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.padding,
                        0,
                        AppSizes.padding,
                        AppSizes.paddingLarge * 4,
                      ),
                      itemCount: state.expenses.length + (state.hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= state.expenses.length) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSizes.padding),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        return _ExpenseCard(expense: state.expenses[index]);
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ExpenseSummary extends ConsumerWidget {
  final double total;
  final int count;

  const _ExpenseSummary({
    required this.total,
    required this.count,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Card(
      margin: const EdgeInsets.all(AppSizes.padding),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.padding),
        child: Row(
          children: [
            const Icon(Icons.account_balance_wallet_outlined),
            const SizedBox(width: AppSizes.padding),
            Expanded(child: Text(s.localExpensesCount(count))),
            Text(
              LakAmountInput.formatLak(total, fractionDigits: 2),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseCard extends ConsumerWidget {
  final ExpenseEntity expense;

  const _ExpenseCard({required this.expense});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.paddingSmall),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.payments_outlined)),
        title: Text(expense.type, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          '${expense.category ?? s.uncategorized} · ${_date(expense.date)}'
          ' · ${_paymentLabel(s, expense.paymentMethod)}'
          '${expense.note == null ? '' : '\n${expense.note}'}',
        ),
        isThreeLine: expense.note != null,
        trailing: Text(
          LakAmountInput.formatLak(expense.amount, fractionDigits: 2),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  String _date(DateTime value) {
    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  }

  String _paymentLabel(dynamic s, PaymentMethod method) {
    return switch (method) {
      PaymentMethod.cash => s.cash,
      PaymentMethod.card => s.card,
      PaymentMethod.transfer => s.transfer,
    };
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingSmall),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
        ),
      ),
    );
  }
}

class CreateExpenseRequest {
  final DateTime date;
  final String type;
  final String? category;
  final double amount;
  final PaymentMethod paymentMethod;
  final String? note;

  const CreateExpenseRequest({
    required this.date,
    required this.type,
    required this.amount,
    required this.paymentMethod,
    this.category,
    this.note,
  });
}

class CreateExpenseDialog {
  CreateExpenseDialog._();

  static Future<CreateExpenseRequest?> show(BuildContext context) {
    return showDialog<CreateExpenseRequest>(
      context: context,
      builder: (context) => const _CreateExpenseDialogContent(),
    );
  }
}

class _CreateExpenseDialogContent extends ConsumerStatefulWidget {
  const _CreateExpenseDialogContent();

  @override
  ConsumerState<_CreateExpenseDialogContent> createState() => _CreateExpenseDialogContentState();
}

class _CreateExpenseDialogContentState extends ConsumerState<_CreateExpenseDialogContent> {
  final _formKey = GlobalKey<FormState>();
  final _typeController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _date = DateTime.now();
  String? _category = 'Purchases';
  String? _selectedTechNo;
  PaymentMethod _paymentMethod = PaymentMethod.cash;

  @override
  void dispose() {
    _typeController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return AlertDialog(
      title: Text(s.addExpense),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
                  ),
                ),
                const SizedBox(height: AppSizes.padding),
                TextFormField(
                  controller: _typeController,
                  decoration: InputDecoration(
                    labelText: s.expenseItem,
                    hintText: s.expenseItemHint,
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty ? s.enterExpenseItem : null,
                ),
                const SizedBox(height: AppSizes.padding),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: InputDecoration(labelText: s.category),
                  items: const [
                    'Purchases',
                    'Wages',
                    'Utilities',
                    'Rent',
                    'Settlement',
                    'Transport',
                    'Tech Advance',
                    'Other'
                  ]
                      .map((category) => DropdownMenuItem(
                            value: category,
                            child: Text(category == 'Tech Advance' ? s.techAdvance : category),
                          ))
                      .toList(growable: false),
                  onChanged: (category) {
                    setState(() {
                      _category = category;
                      if (category == 'Tech Advance' && _selectedTechNo != null) {
                        _typeController.text = '${s.techAdvance} $_selectedTechNo';
                      }
                    });
                  },
                ),
                if (_category == 'Tech Advance') ...[
                  const SizedBox(height: AppSizes.padding),
                  DropdownButtonFormField<String>(
                    value: _selectedTechNo,
                    decoration: InputDecoration(labelText: '${s.navTechnicians} *'),
                    items: ref.watch(technicianNotifierProvider).technicians.map((t) {
                      return DropdownMenuItem(
                        value: t.techNo,
                        child: Text('${t.techNo} - ${t.name}'),
                      );
                    }).toList(growable: false),
                    onChanged: (techNo) {
                      setState(() {
                        _selectedTechNo = techNo;
                        _typeController.text = '${s.techAdvance} $techNo';
                        if (_noteController.text.isEmpty) {
                          _noteController.text = '[tech:$techNo]';
                        }
                      });
                    },
                    validator: (v) => v == null ? s.selectTechnician : null,
                  ),
                ],
                const SizedBox(height: AppSizes.padding),
                LakAmountField(
                  controller: _amountController,
                  label: s.amount,
                  validator: (value) {
                    final amount = LakAmountInput.parseToLak(value);
                    if (amount == null || amount <= 0) {
                      return s.enterAmountGt0;
                    }

                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.padding),
                DropdownButtonFormField<PaymentMethod>(
                  value: _paymentMethod,
                  decoration: InputDecoration(labelText: s.paymentMethod),
                  items: [
                    DropdownMenuItem(value: PaymentMethod.cash, child: Text(s.cash)),
                    DropdownMenuItem(value: PaymentMethod.card, child: Text(s.card)),
                    DropdownMenuItem(value: PaymentMethod.transfer, child: Text(s.transfer)),
                  ],
                  onChanged: (method) {
                    if (method != null) {
                      setState(() => _paymentMethod = method);
                    }
                  },
                ),
                const SizedBox(height: AppSizes.padding),
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: s.noteOptional),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }

            var note = _noteController.text.trim();
            if (_category == 'Tech Advance' && _selectedTechNo != null) {
              final tag = '[tech:$_selectedTechNo]';
              if (!note.contains(tag)) {
                note = note.isEmpty ? tag : '$note $tag';
              }
            }

            Navigator.pop(
              context,
              CreateExpenseRequest(
                date: _date,
                type: _typeController.text.trim(),
                category: _category,
                amount: LakAmountInput.parseToLak(_amountController.text)!,
                paymentMethod: _paymentMethod,
                note: note.isEmpty ? null : note,
              ),
            );
          },
          child: Text(s.saveExpense),
        ),
      ],
    );
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (selected != null) {
      setState(() => _date = selected);
    }
  }
}
