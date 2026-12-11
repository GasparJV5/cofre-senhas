import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/vault_home_screen.dart';
import 'services/vault_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(CofreSenhasApp(controller: VaultController()));
}

class CofreSenhasApp extends StatefulWidget {
  const CofreSenhasApp({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<CofreSenhasApp> createState() => _CofreSenhasAppState();
}

class _CofreSenhasAppState extends State<CofreSenhasApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Bloqueia o cofre automaticamente ao enviar o app para segundo plano no celular.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (widget.controller.isUnlocked) {
        widget.controller.lock();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0B1220);
    const surface = Color(0xFF111C2E);

    return MaterialApp(
      title: 'Cofre de Senhas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF38BDF8),
          brightness: Brightness.dark,
          surface: surface,
        ),
        cardTheme: CardThemeData(
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.white12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF0F172A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white12),
          ),
        ),
      ),
      home: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          if (!widget.controller.isInitialized) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (widget.controller.isUnlocked) {
            return VaultHomeScreen(controller: widget.controller);
          }
          return AuthScreen(controller: widget.controller);
        },
      ),
    );
  }
}
