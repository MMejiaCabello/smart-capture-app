/// Pantalla de confirmación de solo lectura del local asignado por ITSE.
///
/// El operador no puede elegir otro local aquí: solo confirma la asignación
/// que devolvió `/mobile/config`. Se muestra la primera vez que se confirma
/// una sesión y de nuevo cada vez que [AuthService.checkSession] detecta que
/// ITSE cambió la asignación.
library;

import 'package:flutter/material.dart';
import '../models/mobile_config.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import 'home_screen.dart';

class LocalConfirmationScreen extends StatefulWidget {
  final MobileConfig config;

  const LocalConfirmationScreen({super.key, required this.config});

  @override
  State<LocalConfirmationScreen> createState() =>
      _LocalConfirmationScreenState();
}

class _LocalConfirmationScreenState extends State<LocalConfirmationScreen> {
  final AuthService _authService = AuthService();
  bool _guardando = false;

  Future<void> _confirmar() async {
    setState(() => _guardando = true);
    await _authService.confirmLocal(widget.config);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final local = widget.config.local;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppDimensions.paddingL),
                children: [
                  _buildCampo('RUC', local.ruc),
                  _buildCampo('Código de local', local.codigoLocal),
                  _buildCampo('Nombre del local', local.nombreLocal),
                  _buildCampo('Responsable', local.responsable),
                  _buildCampo('Provincia', local.provincia),
                  _buildCampo('Departamento', local.departamento),
                  _buildCampo('Distrito', local.distrito),
                  _buildCampo('Formato', local.formato),
                  _buildCampo('Vencimiento ITSE', local.fechaVencimientoItse),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _guardando ? null : _confirmar,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(
                    _guardando ? 'Confirmando...' : 'Confirmar y continuar',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: const BoxDecoration(color: AppColors.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.store_outlined, color: Colors.white, size: 40),
          const SizedBox(height: AppDimensions.paddingM),
          const Text(
            'Local asignado por ITSE',
            style: TextStyle(
              color: Colors.white,
              fontSize: AppDimensions.fontSizeXXL,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingS),
          Text(
            'Confirma que este es el local donde está instalada la app. '
            'El administrador de ITSE es quien puede cambiar esta '
            'asignación.',
            style: TextStyle(
              color: Colors.white.withAlpha(220),
              fontSize: AppDimensions.fontSizeM,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCampo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.paddingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppDimensions.fontSizeS,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? '—' : value,
            style: const TextStyle(
              fontSize: AppDimensions.fontSizeL,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
