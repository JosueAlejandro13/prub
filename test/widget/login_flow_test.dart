import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiverse_explorers/features/auth/domain/models/researcher.dart';
import 'package:multiverse_explorers/features/auth/presentation/providers/auth_provider.dart';
import 'package:multiverse_explorers/features/auth/presentation/screens/login_screen.dart';

class _StubAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(isLoading: false);

  @override
  Future<bool> login(String phone, String code, {bool remember = true}) async {
    state = AuthState(
      researcher: Researcher(
        phone: phone,
        token: 'stub-token',
        sessionStartedAt: DateTime(2026, 12, 4),
      ),
      isLoading: false,
    );
    return true;
  }
}

void main() {
  testWidgets(
    'LoginScreen muestra paso Verificar Código sin campo de celular, con cajas OTP y contador de reenvío',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith(_StubAuthNotifier.new),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      // Paso 1: ingresar número y avanzar
      expect(find.text('Número de celular'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '5621915171');
      await tester.tap(find.text('VERIFICAR NÚMERO'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(seconds: 4));

      // Paso 2: título Verificar Código con logo centrado, sin flecha ni badge de verificación, sin campo celular
      expect(find.text('Verificar Código'), findsOneWidget);
      expect(find.text('🛸'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left_rounded), findsNothing);
      expect(find.text('Verificación'), findsNothing);
      expect(find.text('Número de celular'), findsNothing);
      expect(find.text('Código de seguridad'), findsOneWidget);
      expect(find.text('Recordar sesión en este dispositivo'), findsOneWidget);
      expect(find.text('INICIAR SESIÓN'), findsOneWidget);
      expect(find.textContaining('Reenviar código en'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(4));

      // Avanzar 40s para habilitar Reenviar código y probar overlay loading
      await tester.pump(const Duration(seconds: 40));
      expect(find.text('Reenviar código'), findsOneWidget);

      await tester.tap(find.text('Reenviar código'));
      await tester.pump();
      expect(find.text('Reenviando código...'), findsOneWidget);

      // Finaliza overlay y timers de snackbar/contador
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Reenviando código...'), findsNothing);
      expect(find.textContaining('Reenviar código en'), findsOneWidget);
    },
  );
}
