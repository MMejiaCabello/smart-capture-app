/// Pantalla principal - Lista de documentos.
/// 
/// Esta pantalla muestra la lista de documentos creados por el usuario
/// y proporciona acceso para crear nuevos documentos.
library;

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document.dart';
import '../models/local.dart';
import '../utils/constants.dart';
import 'create_document_screen.dart';
import 'login_screen.dart';

/// Pantalla principal de la aplicación
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static final List<Document> _sessionDocuments = [];

  static void addSubmittedDocument(Document document) {
    _sessionDocuments.add(document);
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Document> _documents = [];
  bool _isLoading = false;
  String? _errorMessage;
  Local? _localConfigurado;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
    _cargarLocal();
  }

  Future<void> _cargarLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('local_configurado');
    if (json != null && mounted) {
      setState(() => _localConfigurado = Local.fromJson(jsonDecode(json)));
    }
  }

  Future<void> _loadDocuments() async {
    setState(() {
      _isLoading = false;
      _errorMessage = null;
      _documents = List.of(HomeScreen._sessionDocuments);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.homeTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDocuments,
            tooltip: 'Actualizar',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _cerrarSesion,
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_localConfigurado != null) _buildBannerTienda(),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewDocument,
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.btnNewDocument),
      ),
    );
  }

  Widget _buildBannerTienda() {
    final local = _localConfigurado!;
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on, color: Colors.white, size: 18),
          const SizedBox(width: AppDimensions.paddingS),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${local.codigoLocal} — ${local.nombreLocal}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: AppDimensions.fontSizeM,
                  ),
                ),
                Text(
                  '${local.ruc}  ·  ${local.distrito}  ·  ${local.formato}',
                  style: TextStyle(
                    color: Colors.white.withAlpha(200),
                    fontSize: AppDimensions.fontSizeS,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text(
          'Al cerrar sesión necesitarás volver a ingresar tus credenciales.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('auth_user_email');
      await prefs.remove('local_configurado');
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  /// Construye el cuerpo de la pantalla
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppColors.error,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingM),
            ElevatedButton(
              onPressed: _loadDocuments,
              child: const Text(AppStrings.btnRetry),
            ),
          ],
        ),
      );
    }

    if (_documents.isEmpty) {
      return _buildEmptyState();
    }

    return _buildDocumentList();
  }

  /// Construye el estado vacío cuando no hay documentos
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_open_outlined,
            size: 80,
            color: AppColors.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: AppDimensions.paddingL),
          const Text(
            AppStrings.msgNoDocuments,
            style: TextStyle(
              fontSize: AppDimensions.fontSizeXL,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingM),
          const Text(
            'Crea tu primer documento para comenzar',
            style: TextStyle(
              fontSize: AppDimensions.fontSizeM,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingXL),
          ElevatedButton.icon(
            onPressed: _createNewDocument,
            icon: const Icon(Icons.add),
            label: const Text(AppStrings.btnNewDocument),
          ),
        ],
      ),
    );
  }

  /// Construye la lista de documentos
  Widget _buildDocumentList() {
    return RefreshIndicator(
      onRefresh: _loadDocuments,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        itemCount: _documents.length,
        itemBuilder: (context, index) {
          final document = _documents[index];
          return _DocumentCard(
            document: document,
            onTap: () => _openDocument(document),
          );
        },
      ),
    );
  }

  /// Navega a la pantalla de creación de documento
  void _createNewDocument() {
    Navigator.push<Document>(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateDocumentScreen(),
      ),
    ).then((newDocument) {
      if (newDocument != null) {
        _loadDocuments();
      }
    });
  }

  /// Abre un documento existente
  void _openDocument(Document document) {
    // TODO: Navegar a pantalla de detalle del documento
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Documento: ${document.storeName}'),
      ),
    );
  }
}

/// Tarjeta de documento individual
class _DocumentCard extends StatelessWidget {
  final Document document;
  final VoidCallback onTap;

  const _DocumentCard({
    required this.document,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Icono de estado
                  _StatusIcon(status: document.status),
                  const SizedBox(width: AppDimensions.paddingM),
                  
                  // Información principal
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          document.storeName.isNotEmpty
                              ? document.storeName
                              : 'Sin nombre',
                          style: const TextStyle(
                            fontSize: AppDimensions.fontSizeL,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ID: ${document.storeId}',
                          style: const TextStyle(
                            fontSize: AppDimensions.fontSizeS,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Contador de páginas
                  if (document.hasPages)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.paddingS,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.photo_library_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${document.pageCount}',
                            style: const TextStyle(
                              fontSize: AppDimensions.fontSizeS,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              
              const Divider(height: AppDimensions.paddingL),
              
              // Información adicional
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    document.municipality,
                    style: const TextStyle(
                      fontSize: AppDimensions.fontSizeS,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    _formatDate(document.createdAt),
                    style: const TextStyle(
                      fontSize: AppDimensions.fontSizeS,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Formatea una fecha para mostrar
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'Ahora';
        }
        return 'Hace ${difference.inMinutes} min';
      }
      return 'Hace ${difference.inHours} h';
    } else if (difference.inDays == 1) {
      return 'Ayer';
    } else if (difference.inDays < 7) {
      return 'Hace ${difference.inDays} días';
    }

    return '${date.day}/${date.month}/${date.year}';
  }
}

/// Icono de estado del documento
class _StatusIcon extends StatelessWidget {
  final DocumentStatus status;

  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    final config = _getStatusConfig();
    
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: config.backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Icon(
        config.icon,
        color: config.iconColor,
        size: 24,
      ),
    );
  }

  _StatusConfig _getStatusConfig() {
    switch (status) {
      case DocumentStatus.draft:
        return _StatusConfig(
          icon: Icons.edit_outlined,
          backgroundColor: Colors.grey.shade200,
          iconColor: Colors.grey.shade700,
        );
      case DocumentStatus.pendingReview:
        return _StatusConfig(
          icon: Icons.photo_library_outlined,
          backgroundColor: AppColors.warning.withOpacity(0.2),
          iconColor: AppColors.warning,
        );
      case DocumentStatus.readyToSubmit:
        return _StatusConfig(
          icon: Icons.check_circle_outline,
          backgroundColor: AppColors.primary.withOpacity(0.2),
          iconColor: AppColors.primary,
        );
      case DocumentStatus.submitted:
        return _StatusConfig(
          icon: Icons.cloud_done_outlined,
          backgroundColor: AppColors.success.withOpacity(0.2),
          iconColor: AppColors.success,
        );
      case DocumentStatus.error:
        return _StatusConfig(
          icon: Icons.error_outline,
          backgroundColor: AppColors.error.withOpacity(0.2),
          iconColor: AppColors.error,
        );
    }
  }
}

/// Configuración de visualización para cada estado
class _StatusConfig {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  _StatusConfig({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });
}
