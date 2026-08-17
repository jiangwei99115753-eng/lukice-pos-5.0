import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lukice_pos/core/services/device/device_approval_qr.dart';
import 'package:lukice_pos/domain/entities/device_registration_entity.dart';

void main() {
  test('approval QR payload matches server JSON shape', () {
    final text = buildDeviceApprovalQrPayload(
      phone: '2094184265',
      deviceId: 'abcdef0123456789',
      registrationId: 'reg-1',
    );
    expect(jsonDecode(text), {
      'v': 1,
      'k': 'a',
      'p': '2094184265',
      'd': 'abcdef0123456789',
      'r': 'reg-1',
    });
    expect(
      deviceApprovalQrPayloadOf(
        const DeviceRegistrationEntity(
          registrationId: 'reg-1',
          phone: '2094184265',
          deviceId: 'abcdef0123456789',
          status: DeviceApprovalStatus.pending,
        ),
      ),
      text,
    );
  });
}
