import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/config/dependencies.dart';
import 'package:iot_mompanion_mobile/data/repositories/auth_repository.dart';
import 'package:iot_mompanion_mobile/domain/models/user.dart';
import 'package:iot_mompanion_mobile/ui/core/app_theme.dart';
import 'package:iot_mompanion_mobile/ui/login/login_screen.dart';
import 'package:iot_mompanion_mobile/ui/login/login_view_model.dart';
import 'package:provider/provider.dart';

Widget _buildLocalLoginApp() {
  return MultiProvider(
    providers: providersLocal(),
    child: Consumer<LoginViewModel>(
      builder: (context, vm, _) => MaterialApp(
        theme: AppTheme.light(),
        home: LoginScreen(viewModel: vm),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'transitions to MFA step and authenticates Operator via providersLocal',
    (tester) async {
      await tester.pumpWidget(_buildLocalLoginApp());

      expect(find.text('IoT Companion'), findsOneWidget);
      expect(find.byKey(const Key('login_email_field')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'operator@iot-platform.com',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'StrongPass123!',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mfa_code_field')), findsOneWidget);
      expect(find.text('Vérifier le code'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('mfa_code_field')), '123456');
      await tester.tap(find.byKey(const Key('mfa_verify_button')));
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(LoginScreen));
      final authRepo = element.read<AuthRepository>();
      expect(authRepo.isAuthenticated, isTrue);
      expect(authRepo.currentUser?.role, UserRole.operator);
    },
  );

  testWidgets(
    'displays error banner when credentials are rejected via providersLocal',
    (tester) async {
      await tester.pumpWidget(_buildLocalLoginApp());

      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'user@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'wrong',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login_error_banner')), findsOneWidget);
      expect(find.text('Identifiants incorrects.'), findsOneWidget);
    },
  );
}
