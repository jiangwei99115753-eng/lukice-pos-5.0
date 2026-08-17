import 'dart:convert';

import '../../../domain/entities/device_registration_entity.dart';

/// Payload shown as QR on the pending screen; 5.0 Server parses the same JSON.
String buildDeviceApprovalQrPayload({
  required String phone,
  required String deviceId,
  required String registrationId,
}) {
  return jsonEncode({
    'v': 1,
    'k': 'a',
    'p': phone.trim(),
    'd': deviceId.trim(),
    'r': registrationId.trim(),
  });
}

String deviceApprovalQrPayloadOf(DeviceRegistrationEntity registration) {
  return buildDeviceApprovalQrPayload(
    phone: registration.phone,
    deviceId: registration.deviceId,
    registrationId: registration.registrationId,
  );
}
