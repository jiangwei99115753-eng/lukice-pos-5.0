import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/technician_entity.dart';
import '../../../providers/locale/locale_notifier.dart';
import '../../../providers/technician/technician_notifier.dart';
import '../../../widgets/app_empty_state.dart';
import 'technician_form_dialog.dart';

class TechniciansScreen extends ConsumerStatefulWidget {
  const TechniciansScreen({super.key});

  @override
  ConsumerState<TechniciansScreen> createState() => _TechniciansScreenState();
}

class _TechniciansScreenState extends ConsumerState<TechniciansScreen> {
  void _editStoreSettings(TechnicianStoreSettings current) {
    final s = ref.read(appStringsProvider);
    final rateCtrl = TextEditingController(text: current.defaultRate.toStringAsFixed(0));
    final bonusCtrl = TextEditingController(text: current.requestBonus.toStringAsFixed(0));
    var mode = current.defaultMode;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(s.storeCommissionRule),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<CommissionMode>(
                  segments: [
                    ButtonSegment(
                      value: CommissionMode.percent,
                      label: Text(s.percentage),
                    ),
                    ButtonSegment(
                      value: CommissionMode.fixed,
                      label: Text(s.fixedAmount),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (set) {
                    setDialogState(() {
                      mode = set.first;
                      if (mode == CommissionMode.percent && rateCtrl.text == '50000') {
                        rateCtrl.text = '30';
                      } else if (mode == CommissionMode.fixed && rateCtrl.text == '30') {
                        rateCtrl.text = '50000';
                      }
                    });
                  },
                ),
                const SizedBox(height: AppSizes.padding),
                TextField(
                  controller: rateCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: mode == CommissionMode.percent
                        ? '${s.percentage} (e.g. 30)'
                        : '${s.fixedAmount} LAK (e.g. 50000)',
                  ),
                ),
                const SizedBox(height: AppSizes.padding),
                TextField(
                  controller: bonusCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '${s.requestBonus} LAK (e.g. 10000)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () {
                final rate = double.tryParse(rateCtrl.text.trim()) ?? 30.0;
                final bonus = double.tryParse(bonusCtrl.text.trim()) ?? 0.0;
                ref.read(technicianNotifierProvider.notifier).updateStoreSettings(
                      TechnicianStoreSettings(
                        defaultMode: mode,
                        defaultRate: rate,
                        requestBonus: bonus,
                      ),
                    );
                Navigator.of(ctx).pop();
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final state = ref.watch(technicianNotifierProvider);
    final notifier = ref.read(technicianNotifierProvider.notifier);
    final settings = state.storeSettings;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.navTechnicians),
        actions: [
          IconButton(
            tooltip: s.storeCommissionRule,
            icon: const Icon(Icons.tune),
            onPressed: () => _editStoreSettings(settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => TechnicianFormDialog.show(context),
        icon: const Icon(Icons.add),
        label: Text(s.addTechnician),
      ),
      body: Column(
        children: [
          // Store default commission banner
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: InkWell(
              onTap: () => _editStoreSettings(settings),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.padding,
                  vertical: AppSizes.paddingSmall,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${s.storeCommissionRule}: '
                        '${settings.defaultMode == CommissionMode.percent ? "${settings.defaultRate.toStringAsFixed(0)}%" : "${settings.defaultRate.toStringAsFixed(0)} LAK"}'
                        '${settings.requestBonus > 0 ? " · ${s.requestBonus} +${settings.requestBonus.toStringAsFixed(0)} LAK" : ""}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.technicians.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppEmptyState(
                              icon: Icons.badge_outlined,
                              title: s.navTechnicians,
                              message: s.noTechniciansYet,
                            ),
                            const SizedBox(height: AppSizes.padding),
                            FilledButton.icon(
                              onPressed: () => TechnicianFormDialog.show(context),
                              icon: const Icon(Icons.add),
                              label: Text(s.addTechnician),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSizes.padding),
                        itemCount: state.technicians.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final tech = state.technicians[index];
                          final modeLabel = switch (tech.commissionMode) {
                            CommissionMode.inherit => s.inheritStore,
                            CommissionMode.percent =>
                              '${tech.rateValue?.toStringAsFixed(0)}%',
                            CommissionMode.fixed =>
                              '${tech.rateValue?.toStringAsFixed(0)} LAK',
                          };

                          return Card(
                            elevation: tech.isActive ? 1 : 0,
                            color: tech.isActive
                                ? null
                                : Theme.of(context).colorScheme.surfaceContainerLow,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: tech.isActive
                                    ? Theme.of(context).colorScheme.primaryContainer
                                    : Theme.of(context).colorScheme.outlineVariant,
                                foregroundColor: tech.isActive
                                    ? Theme.of(context).colorScheme.onPrimaryContainer
                                    : Theme.of(context).colorScheme.outline,
                                child: Text(
                                  tech.techNo,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    tech.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: tech.isActive ? null : Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      modeLabel,
                                      style: Theme.of(context).textTheme.labelSmall,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: tech.phone != null && tech.phone!.isNotEmpty
                                  ? Text(tech.phone!)
                                  : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: tech.isActive,
                                    onChanged: (active) =>
                                        notifier.toggleActive(tech.id, active),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (action) {
                                      if (action == 'edit') {
                                        TechnicianFormDialog.show(context, technician: tech);
                                      } else if (action == 'delete') {
                                        notifier.deleteTechnician(tech.id);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text(s.editTechnician),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text(s.clear),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
