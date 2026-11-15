import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_error_codes.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/printer_profile_entity.dart';
import '../../../providers/locale/locale_notifier.dart';
import '../../../providers/printer/printer_notifier.dart';
import 'receipt_preview_dialog.dart';

class PrinterSettingsScreen extends ConsumerWidget {
  const PrinterSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(printerNotifierProvider);
    final notifier = ref.read(printerNotifierProvider.notifier);
    final s = ref.watch(appStringsProvider);

    Future<void> addNetworkManually() async {
      final networkPrinter = await NetworkPrinterDialog.show(context);

      if (networkPrinter == null || !context.mounted) {
        return;
      }

      final confirmed = await ConfirmPrinterDialog.show(
        context,
        printer: PrinterProfileEntity(
          id: 'network:${networkPrinter.host}:${networkPrinter.port}',
          name: networkPrinter.name.trim().isEmpty
              ? networkPrinter.host
              : networkPrinter.name.trim(),
          connectionKind: PrinterConnectionKind.network,
          paperWidth: networkPrinter.paperWidth,
          address: networkPrinter.host,
          port: networkPrinter.port,
        ),
        initialPaperWidth: networkPrinter.paperWidth,
      );

      if (confirmed == null || !context.mounted) {
        return;
      }

      final success = await notifier.addNetworkPrinter(
        name: networkPrinter.name,
        host: networkPrinter.host,
        port: networkPrinter.port,
        paperWidth: confirmed.paperWidth,
        role: confirmed.role,
      );

      if (context.mounted) {
        final latestState = ref.read(printerNotifierProvider);
        _showResult(
          context,
          success,
          success
              ? s.assignedAs(_stationLabel(s, confirmed.role))
              : AppErrors.warningFrom(latestState.error ?? AppErrors.printerConnectFailed),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(s.printer),
        actions: [
          IconButton(
            onPressed: () => ReceiptPreviewDialog.show(context, ref: ref),
            tooltip: s.receiptPreview,
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: s.more,
            onSelected: (value) {
              if (value == 'manual_network' && !state.isConnecting) {
                unawaited(addNetworkManually());
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'manual_network',
                child: Text(s.addIpManually),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isScanning ? null : notifier.scan,
        icon: state.isScanning
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.search),
        label: Text(state.isScanning ? s.scanning : s.autoScan),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.padding),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(s.frontKitchenHintTitle),
              subtitle: Text(s.frontKitchenHintBody),
            ),
          ),
          const SizedBox(height: AppSizes.padding),
          if (state.error != null) ...[
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(state.error!),
              ),
            ),
            const SizedBox(height: AppSizes.padding),
          ],
          _StationPrinterCard(
            title: s.frontPrinter,
            subtitle: s.frontPrinterSubtitle,
            printer: state.frontPrinter,
            printerDisplayName: state.frontPrinter == null
                ? null
                : _printerDisplayName(s, state.frontPrinter!),
            isPrinting: state.isPrinting,
            noneAssignedLabel: s.noneAssigned,
            previewLabel: s.preview,
            testPrintLabel: s.testPrint,
            connectionLabel: state.frontPrinter == null
                ? ''
                : '${_connectionLabel(s, state.frontPrinter!.connectionKind)} · ${_paperWidthLabel(state.frontPrinter!.paperWidth)}',
            onPreviewReceipt: () => ReceiptPreviewDialog.show(context, ref: ref),
            showPreview: true,
            onTestPrint: () async {
              final success = await notifier.testPrint(PrinterStationRole.front);

              if (context.mounted) {
                final latestState = ref.read(printerNotifierProvider);
                _showResult(
                  context,
                  success,
                  success
                      ? s.frontTestSent
                      : AppErrors.warningFrom(latestState.error ?? AppErrors.printerTestFailed),
                );
              }
            },
          ),
          const SizedBox(height: AppSizes.padding),
          _StationPrinterCard(
            title: s.kitchenPrinter,
            subtitle: s.kitchenPrinterSubtitle,
            printer: state.kitchenPrinter,
            printerDisplayName: state.kitchenPrinter == null
                ? null
                : _printerDisplayName(s, state.kitchenPrinter!),
            isPrinting: state.isPrinting,
            noneAssignedLabel: s.noneAssigned,
            previewLabel: s.preview,
            testPrintLabel: s.testPrint,
            connectionLabel: state.kitchenPrinter == null
                ? ''
                : '${_connectionLabel(s, state.kitchenPrinter!.connectionKind)} · ${_paperWidthLabel(state.kitchenPrinter!.paperWidth)}',
            showPreview: false,
            onTestPrint: () async {
              final success = await notifier.testPrint(PrinterStationRole.kitchen);

              if (context.mounted) {
                final latestState = ref.read(printerNotifierProvider);
                _showResult(
                  context,
                  success,
                  success
                      ? s.kitchenTestSent
                      : AppErrors.warningFrom(latestState.error ?? AppErrors.printerTestFailed),
                );
              }
            },
          ),
          const SizedBox(height: AppSizes.paddingLarge),
          Text(s.scanResults, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSizes.paddingSmall),
          if (state.isScanning)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.padding),
              child: Row(
                children: [
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: AppSizes.padding),
                  Expanded(child: Text(s.scanning)),
                ],
              ),
            ),
          if (!state.isScanning && state.printers.isEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.print_disabled_outlined),
                title: Text(AppErrors.warningOf(AppErrors.printerNotFound)),
              ),
            )
          else if (state.printers.isNotEmpty)
            ..._groupedPrinterSections(
              state.printers,
              strings: s,
              frontId: state.frontPrinter?.id,
              kitchenId: state.kitchenPrinter?.id,
              isConnecting: state.isConnecting,
              onSelect: (printer) async {
                final initialWidth = state.frontPrinter?.id == printer.id
                    ? state.frontPrinter!.paperWidth
                    : state.kitchenPrinter?.id == printer.id
                        ? state.kitchenPrinter!.paperWidth
                        : printer.paperWidth;
                final confirmed = await ConfirmPrinterDialog.show(
                  context,
                  printer: printer,
                  initialPaperWidth: initialWidth,
                  initialRole: state.kitchenPrinter?.id == printer.id
                      ? PrinterStationRole.kitchen
                      : PrinterStationRole.front,
                );

                if (confirmed == null || !context.mounted) {
                  return;
                }

                final success = await notifier.select(
                  printer,
                  paperWidth: confirmed.paperWidth,
                  role: confirmed.role,
                );

                if (context.mounted) {
                  final latestState = ref.read(printerNotifierProvider);
                  _showResult(
                    context,
                    success,
                    success
                        ? s.assignedPrinterDetail(
                            _printerDisplayName(s, printer),
                            _stationLabel(s, confirmed.role),
                            _paperWidthLabel(confirmed.paperWidth),
                          )
                        : AppErrors.warningFrom(latestState.error ?? AppErrors.printerConnectFailed),
                  );
                }
              },
              onClear: (printer) async {
                final wasAssigned = state.frontPrinter?.id == printer.id ||
                    state.kitchenPrinter?.id == printer.id;
                if (!wasAssigned) {
                  return;
                }
                final success = await notifier.clearAssignmentForPrinter(printer.id);
                if (context.mounted) {
                  _showResult(
                    context,
                    success,
                    success
                        ? s.printerCleared
                        : AppErrors.warningFrom(
                            ref.read(printerNotifierProvider).error ?? AppErrors.operationFailed,
                          ),
                  );
                }
              },
            ),
          const SizedBox(height: AppSizes.paddingLarge * 3),
        ],
      ),
    );
  }

  List<Widget> _groupedPrinterSections(
    List<PrinterProfileEntity> printers, {
    required dynamic strings,
    required String? frontId,
    required String? kitchenId,
    required bool isConnecting,
    required Future<void> Function(PrinterProfileEntity printer) onSelect,
    required Future<void> Function(PrinterProfileEntity printer) onClear,
  }) {
    final s = strings;
    final groups = <PrinterConnectionKind, List<PrinterProfileEntity>>{};
    for (final printer in printers) {
      groups.putIfAbsent(printer.connectionKind, () => []).add(printer);
    }

    const order = [
      PrinterConnectionKind.builtIn,
      PrinterConnectionKind.network,
      PrinterConnectionKind.usb,
      PrinterConnectionKind.bluetooth,
      PrinterConnectionKind.ble,
    ];

    final widgets = <Widget>[];
    for (final kind in order) {
      final list = groups[kind];
      if (list == null || list.isEmpty) {
        continue;
      }
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: AppSizes.padding, bottom: AppSizes.paddingSmall),
          child: Text(
            '${_connectionLabel(s, kind)} (${list.length})',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
      for (final printer in list) {
        final isFront = frontId == printer.id;
        final isKitchen = kitchenId == printer.id;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.paddingSmall),
            child: _PrinterTile(
              printer: printer,
              displayName: _printerDisplayName(s, printer),
              isFront: isFront,
              isKitchen: isKitchen,
              isConnecting: isConnecting,
              frontLabel: s.front,
              kitchenLabel: s.kitchen,
              tapToAssignLabel: s.tapToAssign,
              doubleTapToClearLabel: s.doubleTapToClear,
              connectionLabel: _connectionLabel(s, printer.connectionKind),
              onSelect: () => onSelect(printer),
              onClear: () => onClear(printer),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  void _showResult(BuildContext context, bool success, String message) {
    final text = success ? message : AppErrors.warningFrom(message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: success ? null : Theme.of(context).colorScheme.error,
      ),
    );
  }
}

class _StationPrinterCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final PrinterProfileEntity? printer;
  final String? printerDisplayName;
  final bool isPrinting;
  final bool showPreview;
  final VoidCallback onTestPrint;
  final VoidCallback? onPreviewReceipt;
  final String noneAssignedLabel;
  final String previewLabel;
  final String testPrintLabel;
  final String connectionLabel;

  const _StationPrinterCard({
    required this.title,
    required this.subtitle,
    required this.printer,
    this.printerDisplayName,
    required this.isPrinting,
    required this.showPreview,
    required this.onTestPrint,
    required this.noneAssignedLabel,
    required this.previewLabel,
    required this.testPrintLabel,
    required this.connectionLabel,
    this.onPreviewReceipt,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSizes.paddingSmall),
            Text(
              printer == null ? noneAssignedLabel : (printerDisplayName ?? printer!.name),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (printer != null) ...[
              const SizedBox(height: AppSizes.paddingSmall),
              Text(connectionLabel),
            ],
            const SizedBox(height: AppSizes.padding),
            if (showPreview && onPreviewReceipt != null) ...[
              OutlinedButton.icon(
                onPressed: onPreviewReceipt,
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(previewLabel),
              ),
              const SizedBox(height: AppSizes.paddingSmall),
            ],
            FilledButton.icon(
              onPressed: isPrinting || printer == null ? null : onTestPrint,
              icon: isPrinting
                  ? const SizedBox.square(
                      dimension: AppSizes.padding,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.print),
              label: Text(testPrintLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrinterTile extends StatelessWidget {
  final PrinterProfileEntity printer;
  final String displayName;
  final bool isFront;
  final bool isKitchen;
  final bool isConnecting;
  final VoidCallback onSelect;
  final VoidCallback onClear;
  final String frontLabel;
  final String kitchenLabel;
  final String tapToAssignLabel;
  final String doubleTapToClearLabel;
  final String connectionLabel;

  const _PrinterTile({
    required this.printer,
    required this.displayName,
    required this.isFront,
    required this.isKitchen,
    required this.isConnecting,
    required this.onSelect,
    required this.onClear,
    required this.frontLabel,
    required this.kitchenLabel,
    required this.tapToAssignLabel,
    required this.doubleTapToClearLabel,
    required this.connectionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final assigned = isFront || isKitchen;
    final roleParts = <String>[
      if (isFront) frontLabel,
      if (isKitchen) kitchenLabel,
    ];
    final status = assigned
        ? '${roleParts.join(' · ')} · $doubleTapToClearLabel'
        : tapToAssignLabel;

    return Card(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isConnecting ? null : onSelect,
        onDoubleTap: isConnecting || !assigned ? null : onClear,
        child: ListTile(
          leading: Icon(printer.isBuiltIn ? Icons.point_of_sale : Icons.print_outlined),
          title: Text(displayName),
          subtitle: Text(
            [
              status,
              connectionLabel,
              _paperWidthLabel(printer.paperWidth),
              if (printer.address != null && printer.address!.isNotEmpty) printer.address!,
            ].join(' · '),
          ),
          trailing: assigned
              ? const Icon(Icons.check_circle, color: Colors.green)
              : const Icon(Icons.touch_app_outlined),
        ),
      ),
    );
  }
}

class ConfirmPrinterSelection {
  final PrinterStationRole role;
  final PrinterPaperWidth paperWidth;

  const ConfirmPrinterSelection({
    required this.role,
    required this.paperWidth,
  });
}

/// Selecting a printer requires Confirm: station role + paper width.
class ConfirmPrinterDialog extends ConsumerStatefulWidget {
  final PrinterProfileEntity printer;
  final PrinterPaperWidth initialPaperWidth;
  final PrinterStationRole initialRole;

  const ConfirmPrinterDialog({
    required this.printer,
    required this.initialPaperWidth,
    this.initialRole = PrinterStationRole.front,
    super.key,
  });

  static Future<ConfirmPrinterSelection?> show(
    BuildContext context, {
    required PrinterProfileEntity printer,
    required PrinterPaperWidth initialPaperWidth,
    PrinterStationRole initialRole = PrinterStationRole.front,
  }) {
    return showDialog<ConfirmPrinterSelection>(
      context: context,
      builder: (context) => ConfirmPrinterDialog(
        printer: printer,
        initialPaperWidth: initialPaperWidth,
        initialRole: initialRole,
      ),
    );
  }

  @override
  ConsumerState<ConfirmPrinterDialog> createState() => _ConfirmPrinterDialogState();
}

class _ConfirmPrinterDialogState extends ConsumerState<ConfirmPrinterDialog> {
  late PrinterPaperWidth _paperWidth = widget.initialPaperWidth;
  late PrinterStationRole _role = widget.initialRole;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return AlertDialog(
      title: Text(s.assignPrinter),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_printerDisplayName(s, widget.printer), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(_connectionLabel(s, widget.printer.connectionKind)),
            if (widget.printer.address != null && widget.printer.address!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(widget.printer.address!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: AppSizes.padding),
            Text(s.station, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSizes.paddingSmall),
            ...PrinterStationRole.values.map(
              (role) => RadioListTile<PrinterStationRole>(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: role,
                groupValue: _role,
                title: Text(_stationLabel(s, role)),
                subtitle: Text(
                  role == PrinterStationRole.front
                      ? s.receiptsSettle
                      : s.kitchenTicketsNoPrices,
                ),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _role = value);
                  }
                },
              ),
            ),
            const SizedBox(height: AppSizes.padding),
            Text(
              s.confirmPaperWidth,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSizes.paddingSmall),
            Text(s.paperWidth, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSizes.paddingSmall),
            ...PrinterPaperWidth.values.map(
              (width) => RadioListTile<PrinterPaperWidth>(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: width,
                groupValue: _paperWidth,
                title: Text(_paperWidthLabel(width)),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _paperWidth = value);
                  }
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            ConfirmPrinterSelection(role: _role, paperWidth: _paperWidth),
          ),
          child: Text(s.confirm),
        ),
      ],
    );
  }
}

class NetworkPrinterDialog extends ConsumerStatefulWidget {
  const NetworkPrinterDialog({super.key});

  static Future<NetworkPrinterInput?> show(BuildContext context) {
    return showDialog<NetworkPrinterInput>(
      context: context,
      builder: (context) => const NetworkPrinterDialog(),
    );
  }

  @override
  ConsumerState<NetworkPrinterDialog> createState() => _NetworkPrinterDialogState();
}

class _NetworkPrinterDialogState extends ConsumerState<NetworkPrinterDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '9100');
  PrinterPaperWidth _paperWidth = PrinterPaperWidth.mm72;

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return AlertDialog(
      title: Text(s.addNetworkPrinter),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: s.nameOptional),
              ),
              const SizedBox(height: AppSizes.padding),
              TextFormField(
                controller: _hostController,
                decoration: InputDecoration(labelText: s.ipAddress),
                keyboardType: TextInputType.url,
                validator: (value) => value == null || value.trim().isEmpty ? s.enterIp : null,
              ),
              const SizedBox(height: AppSizes.padding),
              TextFormField(
                controller: _portController,
                decoration: InputDecoration(labelText: s.port),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final port = int.tryParse(value ?? '');

                  return port == null || port < 1 || port > 65535 ? s.enterValidPort : null;
                },
              ),
              const SizedBox(height: AppSizes.padding),
              DropdownButtonFormField<PrinterPaperWidth>(
                value: _paperWidth,
                decoration: InputDecoration(labelText: s.paperWidth),
                items: PrinterPaperWidth.values
                    .map(
                      (width) => DropdownMenuItem(
                        value: width,
                        child: Text(_paperWidthLabel(width)),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _paperWidth = value);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }

            Navigator.of(context).pop(
              NetworkPrinterInput(
                name: _nameController.text.trim(),
                host: _hostController.text.trim(),
                port: int.parse(_portController.text),
                paperWidth: _paperWidth,
              ),
            );
          },
          child: Text(s.next),
        ),
      ],
    );
  }
}

class NetworkPrinterInput {
  final String name;
  final String host;
  final int port;
  final PrinterPaperWidth paperWidth;

  const NetworkPrinterInput({
    required this.name,
    required this.host,
    required this.port,
    required this.paperWidth,
  });
}

String _stationLabel(dynamic s, PrinterStationRole role) {
  return switch (role) {
    PrinterStationRole.front => s.front,
    PrinterStationRole.kitchen => s.kitchen,
  };
}

String _printerDisplayName(dynamic s, PrinterProfileEntity printer) {
  if (printer.isBuiltIn) {
    return s.builtInPrinterName;
  }
  return printer.name;
}

String _connectionLabel(dynamic s, PrinterConnectionKind kind) {
  return switch (kind) {
    PrinterConnectionKind.builtIn => s.builtInConnection,
    PrinterConnectionKind.network => s.network,
    PrinterConnectionKind.bluetooth => s.bluetooth,
    PrinterConnectionKind.ble => s.ble,
    PrinterConnectionKind.usb => s.usb,
  };
}

String _paperWidthLabel(PrinterPaperWidth width) {
  return switch (width) {
    PrinterPaperWidth.mm58 => '58 mm',
    PrinterPaperWidth.mm72 => '72 mm',
    PrinterPaperWidth.mm80 => '80 mm',
  };
}
