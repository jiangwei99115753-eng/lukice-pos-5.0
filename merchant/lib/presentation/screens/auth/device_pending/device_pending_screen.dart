import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/services/device/device_approval_qr.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../providers/auth/auth_notifier.dart';
import '../../../providers/locale/locale_notifier.dart';

class DevicePendingScreen extends ConsumerWidget {
  const DevicePendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final authState = ref.watch(authNotifierProvider);
    final registration = authState.registration;
    final qrPayload = registration == null ? '' : deviceApprovalQrPayloadOf(registration);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.paddingLarge),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 64,
                        color: AppColors.warning,
                      ),
                      const SizedBox(height: AppSizes.padding),
                      Text(
                        s.waitingForDeviceApproval,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: AppSizes.paddingSmall),
                      Text(
                        s.sendApprovalQrToSuperWa,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                      ),
                      if (qrPayload.isNotEmpty) ...[
                        const SizedBox(height: AppSizes.paddingLarge),
                        Center(
                          child: ColoredBox(
                            color: Colors.white,
                            child: QrImageView(
                              data: qrPayload,
                              size: 240,
                              backgroundColor: Colors.white,
                              gapless: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSizes.paddingSmall),
                        Text(
                          s.approvalWillAutoSignIn,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                        ),
                      ],
                      const SizedBox(height: AppSizes.paddingLarge),
                      _RegistrationInfo(
                        phoneLabel: s.phone,
                        deviceIdLabel: s.deviceId,
                        phone: registration?.phone ?? '-',
                        deviceId: registration?.deviceId ?? '-',
                      ),
                      if (authState.error != null) ...[
                        const SizedBox(height: AppSizes.padding),
                        Text(
                          authState.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: AppSizes.paddingLarge),
                      FilledButton.icon(
                        onPressed: authState.isLoading
                            ? null
                            : () {
                                final notifier = ref.read(authNotifierProvider.notifier);
                                notifier.checkRegistration();
                              },
                        icon: authState.isLoading
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh),
                        label: Text(s.checkApprovalStatus),
                      ),
                      const SizedBox(height: AppSizes.paddingSmall),
                      TextButton(
                        onPressed: authState.isLoading
                            ? null
                            : () {
                                final notifier = ref.read(authNotifierProvider.notifier);
                                notifier.signOut();
                              },
                        child: Text(s.cancelAndReturnToSignIn),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegistrationInfo extends StatelessWidget {
  final String phoneLabel;
  final String deviceIdLabel;
  final String phone;
  final String deviceId;

  const _RegistrationInfo({
    required this.phoneLabel,
    required this.deviceIdLabel,
    required this.phone,
    required this.deviceId,
  });

  @override
  Widget build(BuildContext context) {
    final shortDeviceId = deviceId.length > 20 ? '${deviceId.substring(0, 20)}…' : deviceId;

    return Container(
      padding: const EdgeInsets.all(AppSizes.padding),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Column(
        children: [
          _InfoRow(label: phoneLabel, value: phone),
          const SizedBox(height: AppSizes.paddingSmall),
          _InfoRow(label: deviceIdLabel, value: shortDeviceId),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
