import 'package:cofre_senhas/main.dart';
import 'package:cofre_senhas/security/vault_crypto.dart';
import 'package:cofre_senhas/services/vault_controller.dart';
import 'package:cofre_senhas/services/vault_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Primeiro acesso cria cofre protegido e abre tela principal', (
    WidgetTester tester,
  ) async {
    final controller = VaultController(
      storage: InMemoryVaultStorage(),
      crypto: VaultCrypto(defaultIterations: 12000),
    );

    await tester.pumpWidget(CofreSenhasApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Criar cofre protegido'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'SenhaMestraForte#2026');
    await tester.enterText(fields.at(1), 'SenhaMestraForte#2026');
    await tester.pump();

    await tester.tap(find.text('Criar cofre protegido'));
    await tester.pumpAndSettle();

    expect(find.text('Nova senha'), findsOneWidget);
    expect(find.textContaining('protegido(s)'), findsOneWidget);

    await tester.tap(find.byTooltip('Trancar cofre agora'));
    await tester.pumpAndSettle();

    expect(find.text('Desbloquear'), findsOneWidget);
  });
}
