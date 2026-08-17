import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'live_action_form.dart';
import 'pending_form.dart';

Future<T?> pushQuickOp<T>(
  BuildContext context, {
  required String title,
  required Widget body,
}) {
  return Navigator.of(context).push<T>(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: body,
      ),
    ),
  );
}

Future<void> pushLiveOp(
  BuildContext context, {
  required AppState appState,
  required String title,
  required String description,
  required List<FormFieldSpec> fields,
  required Future<Map<String, dynamic>> Function(Map<String, String> values) onSubmit,
  bool notifiesWhatsApp = false,
  String submitLabel = '提交',
}) {
  return pushQuickOp(
    context,
    title: title,
    body: LiveActionPage(
      appState: appState,
      description: description,
      fields: fields,
      onSubmit: onSubmit,
      notifiesWhatsApp: notifiesWhatsApp,
      submitLabel: submitLabel,
    ),
  );
}
