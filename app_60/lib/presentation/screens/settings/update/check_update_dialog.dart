import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../core/errors/app_error_codes.dart';
import '../../../../core/services/update/app_update_service.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/app_update_entity.dart';
import '../../../providers/locale/locale_notifier.dart';

/// Settings → Check for update (Android APK or Linux zip).
class CheckUpdateDialog extends ConsumerStatefulWidget {
  const CheckUpdateDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CheckUpdateDialog(),
    );
  }

  @override
  ConsumerState<CheckUpdateDialog> createState() => _CheckUpdateDialogState();
}

class _CheckUpdateDialogState extends ConsumerState<CheckUpdateDialog> {
  String _status = '';
  String? _error;
  AppUpdateEntity? _update;
  PackageInfo? _packageInfo;
  bool _busy = true;
  double? _progress;
  File? _packageFile;

  @override
  void initState() {
    super.initState();
    _status = ref.read(appStringsProvider).checkingForUpdates;
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final s = ref.read(appStringsProvider);
    setState(() {
      _busy = true;
      _error = null;
      _status = s.checkingForUpdates;
      _progress = null;
      _packageFile = null;
    });

    final info = await PackageInfo.fromPlatform();
    final result = await ref.read(appUpdateServiceProvider).checkForUpdate();
    if (!mounted) return;

    final strings = ref.read(appStringsProvider);
    if (!result.isSuccess) {
      setState(() {
        _busy = false;
        _packageInfo = info;
        _error = result.error ?? AppErrors.warningOf(AppErrors.updateCheckFailed);
        _status = strings.checkFailed;
      });
      return;
    }

    final update = result.data!;
    setState(() {
      _busy = false;
      _packageInfo = info;
      _update = update;
      if (!update.updateAvailable) {
        _status = strings.upToDate;
      } else {
        _status = strings.updateAvailable('${update.versionName}+${update.versionCode}');
      }
    });
  }

  Future<void> _downloadAndInstall() async {
    final update = _update;
    if (update == null || !update.updateAvailable) return;

    if (!AppUpdateService.supportsAutomaticInstall) {
      setState(() {
        _error = ref.read(appStringsProvider).platformUpdateUnsupported;
        _status = ref.read(appStringsProvider).installFailed;
      });
      return;
    }

    final s = ref.read(appStringsProvider);
    setState(() {
      _busy = true;
      _error = null;
      _status = s.downloading;
      _progress = 0;
    });

    final service = ref.read(appUpdateServiceProvider);
    final download = await service.downloadPackage(
      update,
      onProgress: (received, total) {
        if (!mounted) return;
        final strings = ref.read(appStringsProvider);
        setState(() {
          if (total != null && total > 0) {
            _progress = received / total;
            _status = strings.downloadingPercent(
              int.parse(((received / total) * 100).clamp(0, 100).toStringAsFixed(0)),
            );
          } else {
            _progress = null;
            final mb = (received / (1024 * 1024)).toStringAsFixed(1);
            _status = strings.downloadingMb(mb);
          }
        });
      },
    );

    if (!mounted) return;
    final strings = ref.read(appStringsProvider);
    if (!download.isSuccess) {
      setState(() {
        _busy = false;
        _error = download.error;
        _status = strings.downloadFailed;
      });
      return;
    }

    setState(() {
      _packageFile = download.data;
      _status = Platform.isLinux ? strings.applyingLinuxUpdate : strings.openingInstaller;
      _progress = 1;
    });

    final install = await service.installUpdate(update, download.data!);
    if (!mounted) return;

    final afterInstall = ref.read(appStringsProvider);
    setState(() {
      _busy = false;
      if (install.isSuccess) {
        _status = Platform.isLinux
            ? afterInstall.linuxUpdateAppliedHint
            : afterInstall.installerOpenedHint;
        _error = null;
      } else {
        _error = install.error;
        _status = afterInstall.installFailed;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final update = _update;
    final current = _packageInfo == null
        ? '…'
        : '${_packageInfo!.version}+${_packageInfo!.buildNumber}';

    return AlertDialog(
      title: Text(s.checkUpdates),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.currentVersion(current)),
            const SizedBox(height: AppSizes.paddingSmall),
            Text(_status),
            if (_progress != null) ...[
              const SizedBox(height: AppSizes.padding),
              LinearProgressIndicator(value: _progress),
            ] else if (_busy) ...[
              const SizedBox(height: AppSizes.padding),
              const LinearProgressIndicator(),
            ],
            if (update != null && update.updateAvailable) ...[
              const SizedBox(height: AppSizes.padding),
              if (update.releaseNotes.isNotEmpty) Text(update.releaseNotes),
              if (update.fileSize > 0)
                Text(s.sizeMb((update.fileSize / (1024 * 1024)).toStringAsFixed(1))),
              if (update.forceUpdate)
                Text(
                  s.updateRequired,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSizes.padding),
              Text(
                AppErrors.warningFrom(_error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_packageFile != null && _error != null) ...[
              const SizedBox(height: AppSizes.paddingSmall),
              Text(
                s.downloadedPath(_packageFile!.path),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!_busy)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              update?.forceUpdate == true && update?.updateAvailable == true ? s.later : s.close,
            ),
          ),
        if (!_busy && update?.updateAvailable == true && AppUpdateService.supportsAutomaticInstall)
          FilledButton(
            onPressed: _downloadAndInstall,
            child: Text(_packageFile != null ? s.installAgain : s.downloadAndInstall),
          ),
        if (!_busy && update?.updateAvailable == true && !AppUpdateService.supportsAutomaticInstall)
          TextButton(
            onPressed: () {
              setState(() {
                _error = s.platformUpdateUnsupported;
              });
            },
            child: Text(s.downloadAndInstall),
          ),
        if (!_busy && _error != null)
          TextButton(
            onPressed: _check,
            child: Text(s.retry),
          ),
      ],
    );
  }
}
