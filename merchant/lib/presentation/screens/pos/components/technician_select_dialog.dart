import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/product_entity.dart';
import '../../../providers/locale/locale_notifier.dart';
import '../../../providers/technician/technician_notifier.dart';

class SelectedTechnicianResult {
  final String? techNo;
  final String? techName;
  final double? commissionAmount;
  final String? serviceType; // 'turn' | 'request'

  const SelectedTechnicianResult({
    this.techNo,
    this.techName,
    this.commissionAmount,
    this.serviceType,
  });
}

class TechnicianSelectDialog extends ConsumerStatefulWidget {
  final ProductEntity product;

  const TechnicianSelectDialog({super.key, required this.product});

  static Future<SelectedTechnicianResult?> show(
    BuildContext context, {
    required ProductEntity product,
  }) {
    return showDialog<SelectedTechnicianResult>(
      context: context,
      barrierDismissible: true,
      builder: (_) => TechnicianSelectDialog(product: product),
    );
  }

  @override
  ConsumerState<TechnicianSelectDialog> createState() => _TechnicianSelectDialogState();
}

class _TechnicianSelectDialogState extends ConsumerState<TechnicianSelectDialog> {
  bool _isRequest = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final techState = ref.watch(technicianNotifierProvider);
    final activeTechs = techState.activeTechnicians;
    final storeSettings = techState.storeSettings;

    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              s.selectTechnician,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(s.turnService)),
              ButtonSegment(value: true, label: Text(s.requestService)),
            ],
            selected: {_isRequest},
            onSelectionChanged: (set) => setState(() => _isRequest = set.first),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: activeTechs.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingLarge),
                child: Center(
                  child: Text(
                    s.noTechniciansYet,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : SingleChildScrollView(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: activeTechs.map((tech) {
                    final comm = tech.calculateCommission(
                      servicePrice: widget.product.effectivePrice,
                      isRequest: _isRequest,
                      storeSettings: storeSettings,
                    );

                    return InkWell(
                      onTap: () {
                        Navigator.of(context).pop(
                          SelectedTechnicianResult(
                            techNo: tech.techNo,
                            techName: tech.name,
                            commissionAmount: comm,
                            serviceType: _isRequest ? 'request' : 'turn',
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 90,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          color: Theme.of(context).colorScheme.surfaceContainerLow,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                              child: Text(
                                tech.techNo,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              tech.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              comm.toStringAsFixed(0),
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            // Skip / No technician
            Navigator.of(context).pop(const SelectedTechnicianResult());
          },
          child: Text(s.clear),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
      ],
    );
  }
}
