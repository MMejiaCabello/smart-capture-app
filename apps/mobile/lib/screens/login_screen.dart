import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/local.dart';
import '../utils/constants.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _cargando = false;
  bool _mostrarPassword = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _cargando = true; _error = null; });

    try {
      final uri = Uri.parse('${FpsActasConfig.baseUrl}/auth/login');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _emailCtrl.text.trim(),
          'password': _passwordCtrl.text,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final token = data['access_token'] as String;
        final user = data['user'] as Map<String, dynamic>;
        final role = user['role'] as String? ?? '';
        final assignedLocalCode = user['assigned_local'] as String? ?? '';

        if (role != 'local_user') {
          setState(() {
            _error = 'Esta cuenta no tiene permisos para la app móvil.';
            _cargando = false;
          });
          return;
        }

        if (assignedLocalCode.isEmpty) {
          setState(() {
            _error = 'Tu cuenta no tiene un local asignado. Contacta al administrador.';
            _cargando = false;
          });
          return;
        }

        // Buscar el local completo en los assets
        final locales = await Local.cargarDesdeAssets();
        final local = locales.where((l) => l.codigoLocal == assignedLocalCode).firstOrNull;

        if (local == null) {
          setState(() {
            _error = 'Local "$assignedLocalCode" no encontrado. Contacta al administrador.';
            _cargando = false;
          });
          return;
        }

        // Guardar sesión en SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('auth_user_email', user['email'] as String? ?? '');
        await prefs.setString('local_configurado', jsonEncode(local.toJson()));

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (_) => false,
        );
      } else if (response.statusCode == 401) {
        setState(() { _error = 'Correo o contraseña incorrectos.'; });
      } else {
        setState(() { _error = 'Error al conectar con el servidor (${response.statusCode}).'; });
      }
    } on Exception catch (e) {
      setState(() { _error = 'No se pudo conectar al servidor. Verifica tu red.\n($e)'; });
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.all(AppDimensions.paddingL),
                child: _buildForm(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingL,
        vertical: AppDimensions.paddingXL,
      ),
      decoration: const BoxDecoration(color: AppColors.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.document_scanner_outlined, color: Colors.white, size: 48),
          const SizedBox(height: AppDimensions.paddingM),
          const Text(
            'Smart Capture',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingS),
          Text(
            'Inicia sesión con tu cuenta asignada.',
            style: TextStyle(
              color: Colors.white.withAlpha(220),
              fontSize: AppDimensions.fontSizeM,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppDimensions.paddingM),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico',
              prefixIcon: Icon(Icons.email_outlined),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Ingresa tu correo';
              if (!v.contains('@')) return 'Ingresa un correo válido';
              return null;
            },
          ),
          const SizedBox(height: AppDimensions.paddingM),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: !_mostrarPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _login(),
            decoration: InputDecoration(
              labelText: 'Contraseña',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_mostrarPassword ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _mostrarPassword = !_mostrarPassword),
              ),
              border: const OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Ingresa tu contraseña';
              return null;
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: AppDimensions.paddingM),
            Container(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              decoration: BoxDecoration(
                color: AppColors.error.withAlpha(20),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                border: Border.all(color: AppColors.error.withAlpha(80)),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: AppColors.error, size: 18),
                  const SizedBox(width: AppDimensions.paddingS),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(color: AppColors.error, fontSize: AppDimensions.fontSizeS),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.paddingL),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _cargando ? null : _login,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
              ),
              child: _cargando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Iniciar sesión', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
