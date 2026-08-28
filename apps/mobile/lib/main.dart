/// Smart Capture Platform - Aplicación Móvil
///
/// Punto de entrada principal de la aplicación Flutter para captura
/// inteligente de documentos.
///
/// Arquitectura:
/// - Clean Architecture con separación de concerns
/// - UI en lib/screens/ y lib/widgets/
/// - Lógica de negocio en lib/services/
/// - Modelos en lib/models/
/// - Utilidades en lib/utils/
///
/// Características principales:
/// - Captura de documentos con cámara en tiempo real
/// - Análisis de calidad (nitidez, inclinación, completitud)
/// - Guía visual con mensajes en español
/// - Gestión de documentos multi-página
/// - Envío a backend
library;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/document.dart';
import 'screens/login_screen.dart';
import 'screens/session_gate_screen.dart';
import 'utils/constants.dart';

/// Punto de entrada principal de la aplicación
void main() async {
  // Asegurar que Flutter está inicializado
  WidgetsFlutterBinding.ensureInitialized();

  // Configurar orientación preferida
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Configurar estilo de la barra de estado
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final cameras = await availableCameras();
  final prefs = await SharedPreferences.getInstance();
  // La sesión existe si hay un token y un local configurado guardados al hacer login
  final sesionIniciada =
      prefs.containsKey('auth_token') && prefs.containsKey('local_configurado');

  runApp(SmartCaptureApp(cameras: cameras, yaConfigurado: sesionIniciada));
}

/// Widget principal de la aplicación
class SmartCaptureApp extends StatelessWidget {
  final List<CameraDescription> cameras;
  final bool yaConfigurado;

  const SmartCaptureApp({
    super.key,
    required this.cameras,
    this.yaConfigurado = false,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Configuración básica
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,

      // Tema de la aplicación
      theme: AppTheme.lightTheme,

      // Tema oscuro (opcional)
      darkTheme: ThemeData.dark(useMaterial3: true),

      initialRoute: '/',
      routes: {
        '/': (context) =>
            yaConfigurado ? const SessionGateScreen() : const LoginScreen(),
        // Las demás rutas se manejan mediante navegación directa
        // ya que requieren parámetros específicos
      },

      // Configuración de transiciones de página
      onGenerateRoute: (settings) {
        // Aquí se pueden definir transiciones personalizadas
        return null;
      },

      // Manejo de rutas desconocidas
      onUnknownRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const Scaffold(
            body: Center(
              child: Text('Página no encontrada'),
            ),
          ),
        );
      },
    );
  }
}

/// Provider para gestión de estado global (si se necesita)
///
/// Este provider puede usarse para compartir estado entre widgets
/// usando el patrón Provider o InheritedWidget.
class AppState extends InheritedWidget {
  /// Documento actual en edición
  final Document? currentDocument;

  /// Callback para actualizar el documento actual
  final Function(Document)? onDocumentChanged;

  const AppState({
    super.key,
    required super.child,
    this.currentDocument,
    this.onDocumentChanged,
  });

  /// Obtiene el estado más cercano en el árbol de widgets
  static AppState? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppState>();
  }

  @override
  bool updateShouldNotify(AppState oldWidget) {
    return currentDocument != oldWidget.currentDocument;
  }
}
