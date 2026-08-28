/// Puerta de entrada al arrancar la app cuando ya existe una sesión guardada
/// (`auth_token` + `local_configurado`).
///
/// Vuelve a validar `/mobile/config` con el token vigente antes de decidir a
/// dónde navegar, según el punto 9 del flujo de asignación de local:
/// - Local sin cambios → Home directo (experiencia rápida).
/// - Local reasignado por ITSE → pantalla de confirmación de nuevo.
/// - Token vencido/; sin local asignado → login (con mensaje).
/// - Error transitorio (red, formato, 5xx) → no bloquea: entra a Home con la
///   configuración ya confirmada localmente.
library;

import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import 'home_screen.dart';
import 'local_confirmation_screen.dart';
import 'login_screen.dart';

class SessionGateScreen extends StatefulWidget {
  const SessionGateScreen({super.key});

  @override
  State<SessionGateScreen> createState() => _SessionGateScreenState();
}

class _SessionGateScreenState extends State<SessionGateScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final result = await _authService.checkSession();
    if (!mounted) return;

    switch (result.status) {
      case ConfigStatus.unchanged:
      case ConfigStatus.error:
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (_) => false,
        );
      case ConfigStatus.changed:
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => LocalConfirmationScreen(config: result.config!),
          ),
          (_) => false,
        );
      case ConfigStatus.sessionExpired:
      case ConfigStatus.noLocalAssigned:
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => LoginScreen(mensajeInicial: result.message),
          ),
          (_) => false,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
