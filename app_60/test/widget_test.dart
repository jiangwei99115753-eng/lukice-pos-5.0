import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lukice_pos/app/app.dart';
import 'package:lukice_pos/core/app_brand.dart';
import 'package:lukice_pos/presentation/providers/auth/auth_notifier.dart';
import 'package:lukice_pos/presentation/providers/auth/auth_state.dart';

void main() {
  testWidgets('shows the sign-in screen without an active session', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(_TestAuthNotifier.new),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(kAppDisplayName), findsOneWidget);
    expect(find.text('Account / phone'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}

class _TestAuthNotifier extends AuthNotifier {
  @override
  AuthState build() {
    return const AuthState();
  }
}
