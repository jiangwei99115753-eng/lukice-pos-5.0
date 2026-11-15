import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_error_codes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/sync_queue_item_entity.dart';
import '../../../providers/locale/locale_notifier.dart';
import '../../../providers/sync/sync_notifier.dart';

class SyncStatusScreen extends ConsumerStatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  ConsumerState<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends ConsumerState<SyncStatusScreen> {
  String _formatError(AppStrings s, String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return '';
    }
    final code = AppErrors.normalize(raw);
    if (AppErrors.isSessionExpiredCode(code)) {
      return s.sessionExpiredUploadHint;
    }
    if (AppErrors.isCode(raw) || AppErrors.isCode(code)) {
      return '${s.uploadErrorLabel(code)}\n${AppErrors.meaningOf(code) ?? ''}'.trim();
    }
    return raw;
  }

  Future<void> _forceUpload() async {
    final s = ref.read(appStringsProvider);
    final notifier = ref.read(syncNotifierProvider.notifier);
    final ok = await notifier.forceUploadNow();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? s.forceUploadSuccess : s.forceUploadFailed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final state = ref.watch(syncNotifierProvider);
    final notifier = ref.read(syncNotifierProvider.notifier);
    final status = state.status;
    final pendingTotal = (status?.pendingSales ?? 0) + (status?.pendingExpenses ?? 0);
    final failedTotal = status?.failedItems ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.dataSync),
        actions: [
          IconButton(
            tooltip: s.refreshStatus,
            onPressed: state.isLoading || state.isSyncing ? null : notifier.loadStatus,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: notifier.loadStatus,
        child: ListView(
          padding: const EdgeInsets.all(AppSizes.padding),
          children: [
            if (state.isSyncing) const LinearProgressIndicator(),
            if (state.isSyncing) const SizedBox(height: AppSizes.padding),
            _ConnectionCard(
              isConfigured: state.isConfigured,
              configuredTitle: s.googleSheetConfigured,
              notConfiguredTitle: s.googleSheetNotConfigured,
            ),
            const SizedBox(height: AppSizes.padding),
            FilledButton.icon(
              onPressed: state.isSyncing || !state.isConfigured ? null : _forceUpload,
              icon: state.isSyncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(state.isSyncing ? s.forceUploadRunning : s.forceUploadNow),
            ),
            const SizedBox(height: AppSizes.padding),
            if (state.error != null) ...[
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text(_formatError(s, state.error)),
                ),
              ),
              const SizedBox(height: AppSizes.padding),
            ],
            if (state.isLoading && status == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSizes.paddingLarge),
                  child: CircularProgressIndicator(),
                ),
              )
            else ...[
              _QueueCard(
                title: s.pendingSalesRefunds,
                count: status?.pendingSales ?? 0,
                icon: Icons.receipt_long_outlined,
              ),
              const SizedBox(height: AppSizes.paddingSmall),
              _QueueCard(
                title: s.pendingExpenses,
                count: status?.pendingExpenses ?? 0,
                icon: Icons.payments_outlined,
              ),
              const SizedBox(height: AppSizes.paddingSmall),
              _QueueCard(
                title: s.failedUploads,
                count: failedTotal,
                icon: Icons.warning_amber_outlined,
                isError: failedTotal > 0,
              ),
              const SizedBox(height: AppSizes.padding),
              Text(
                s.syncAutoHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSizes.paddingLarge),
              _TimeRow(label: s.lastAttempt, value: _formatDateTime(s, status?.lastAttemptAt)),
              const SizedBox(height: AppSizes.paddingSmall),
              _TimeRow(label: s.lastCompleted, value: _formatDateTime(s, status?.lastCompletedAt)),
              if (state.pendingItems.isNotEmpty) ...[
                const SizedBox(height: AppSizes.paddingLarge),
                Text(
                  s.notUploadedListTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSizes.paddingSmall),
                ...state.pendingItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.paddingSmall),
                    child: _PendingItemCard(
                      item: item,
                      statusLabel: item.isFailed ? s.statusFailed : s.statusPending,
                      errorText: (item.lastError?.trim().isNotEmpty ?? false)
                          ? _formatError(s, item.lastError)
                          : null,
                      retriedLabel: s.retriedTimes(item.attempts),
                    ),
                  ),
                ),
              ] else if (pendingTotal == 0 && failedTotal == 0) ...[
                const SizedBox(height: AppSizes.paddingLarge),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.cloud_done_outlined),
                    title: Text(s.forceUploadSuccess),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String _formatDateTime(AppStrings s, DateTime? value) {
    if (value == null) {
      return s.noneYet;
    }

    final local = value.toLocal();
    String twoDigits(int number) => number.toString().padLeft(2, '0');

    return '${local.year}-${twoDigits(local.month)}-${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }
}

class _ConnectionCard extends StatelessWidget {
  final bool isConfigured;
  final String configuredTitle;
  final String notConfiguredTitle;

  const _ConnectionCard({
    required this.isConfigured,
    required this.configuredTitle,
    required this.notConfiguredTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(isConfigured ? Icons.cloud_done_outlined : Icons.cloud_off_outlined),
        title: Text(isConfigured ? configuredTitle : notConfiguredTitle),
      ),
    );
  }
}

class _QueueCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final bool isError;

  const _QueueCard({
    required this.title,
    required this.count,
    required this.icon,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError ? Theme.of(context).colorScheme.error : null;

    return Card(
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title),
        trailing: Text(
          count.toString(),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
      ),
    );
  }
}

class _PendingItemCard extends StatelessWidget {
  final SyncQueueItemEntity item;
  final String statusLabel;
  final String? errorText;
  final String retriedLabel;

  const _PendingItemCard({
    required this.item,
    required this.statusLabel,
    this.errorText,
    required this.retriedLabel,
  });

  @override
  Widget build(BuildContext context) {
    final amountText = item.amount != null ? '₭${item.amount!.toStringAsFixed(0)}' : null;
    final titleParts = <String>[
      item.typeLabel,
      if (item.detail != null && item.detail!.isNotEmpty) item.detail!,
      if (amountText != null) amountText,
      statusLabel,
    ];

    return Card(
      color: item.isFailed ? Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.35) : null,
      child: ListTile(
        leading: Icon(
          item.isFailed ? Icons.error_outline : Icons.schedule_outlined,
          color: item.isFailed ? Theme.of(context).colorScheme.error : null,
        ),
        title: Text(titleParts.join(' · ')),
        subtitle: Text(
          [
            retriedLabel,
            if ((errorText?.isNotEmpty ?? false)) errorText!,
          ].join('\n'),
        ),
        isThreeLine: (errorText?.isNotEmpty ?? false),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  final String label;
  final String value;

  const _TimeRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
