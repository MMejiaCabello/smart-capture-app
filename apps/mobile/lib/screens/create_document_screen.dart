/// Pantalla de creación de documento.
/// 
/// Esta pantalla permite al usuario ingresar los datos iniciales del
/// documento: ID de tienda, nombre, municipio y notas opcionales.
library;

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document.dart';
import '../models/local.dart';
import '../utils/constants.dart';
import 'capture_screen.dart';

/// Pantalla de creación de nuevo documento
class CreateDocumentScreen extends StatefulWidget {
  const CreateDocumentScreen({super.key});

  @override
  State<CreateDocumentScreen> createState() => _CreateDocumentScreenState();
}

class _CreateDocumentScreenState extends State<CreateDocumentScreen> {
  /// Clave del formulario para validación
  final _formKey = GlobalKey<FormState>();
  
  /// Controladores de texto
  final _storeIdController = TextEditingController();
  final _storeNameController = TextEditingController();
  final _municipalityController = TextEditingController();
  final _notesController = TextEditingController();
  
  bool _isLoading = false;
  Local? _localConfigurado;

  @override
  void initState() {
    super.initState();
    _cargarLocalConfigurado();
  }

  Future<void> _cargarLocalConfigurado() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('local_configurado');
    if (json != null) {
      final local = Local.fromJson(jsonDecode(json));
      setState(() {
        _localConfigurado = local;
        _storeIdController.text = local.codigoLocal;
        _storeNameController.text = local.nombreLocal;
        _municipalityController.text = local.distrito;
      });
    }
  }

  @override
  void dispose() {
    _storeIdController.dispose();
    _storeNameController.dispose();
    _municipalityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.createDocumentTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _buildBody(),
    );
  }

  /// Construye el cuerpo de la pantalla
  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            if (_localConfigurado != null) _buildBannerLocal(),
            const SizedBox(height: AppDimensions.paddingL),

            // Campo: ID de Tienda
            _buildTextField(
              controller: _storeIdController,
              label: AppStrings.labelStoreId,
              hint: AppStrings.hintStoreId,
              prefixIcon: Icons.store_outlined,
              validator: _validateRequired,
              textInputAction: TextInputAction.next,
            ),
            
            const SizedBox(height: AppDimensions.paddingM),
            
            // Campo: Nombre de Tienda
            _buildTextField(
              controller: _storeNameController,
              label: AppStrings.labelStoreName,
              hint: AppStrings.hintStoreName,
              prefixIcon: Icons.business_outlined,
              validator: _validateRequired,
              textInputAction: TextInputAction.next,
            ),
            
            const SizedBox(height: AppDimensions.paddingM),
            
            // Campo: Municipio
            _buildTextField(
              controller: _municipalityController,
              label: AppStrings.labelMunicipality,
              hint: AppStrings.hintMunicipality,
              prefixIcon: Icons.location_on_outlined,
              validator: _validateRequired,
              textInputAction: TextInputAction.next,
            ),
            
            const SizedBox(height: AppDimensions.paddingM),
            
            // Campo: Notas (opcional)
            _buildTextField(
              controller: _notesController,
              label: AppStrings.labelNotes,
              hint: AppStrings.hintNotes,
              prefixIcon: Icons.notes_outlined,
              maxLines: 3,
              textInputAction: TextInputAction.done,
            ),
            
            const SizedBox(height: AppDimensions.paddingXL),
            
            // Botón continuar
            _buildContinueButton(),
          ],
        ),
      ),
    );
  }

  /// Construye el encabezado informativo
  Widget _buildBannerLocal() {
    final local = _localConfigurado!;
    return Container(
      margin: const EdgeInsets.only(top: AppDimensions.paddingM),
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.success.withAlpha(20),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.success.withAlpha(80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.store, color: AppColors.success, size: 20),
          const SizedBox(width: AppDimensions.paddingS),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${local.codigoLocal} — ${local.nombreLocal}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: AppDimensions.fontSizeM,
                    color: AppColors.success,
                  ),
                ),
                Text(
                  '${local.distrito} · ${local.formato} · Resp: ${local.responsable}',
                  style: const TextStyle(
                    fontSize: AppDimensions.fontSizeS,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.paddingS),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_outline,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppDimensions.paddingM),
          const Expanded(
            child: Text(
              'Ingresa los datos del documento. Podrás capturar las páginas en el siguiente paso.',
              style: TextStyle(
                fontSize: AppDimensions.fontSizeM,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Construye un campo de texto estilizado
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData prefixIcon,
    String? Function(String?)? validator,
    int maxLines = 1,
    TextInputAction? textInputAction,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(prefixIcon),
        alignLabelWithHint: maxLines > 1,
      ),
      validator: validator,
      maxLines: maxLines,
      textInputAction: textInputAction,
      enabled: !_isLoading,
    );
  }

  /// Construye el botón de continuar
  Widget _buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      height: AppDimensions.buttonHeight,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _onContinue,
        child: _isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(AppStrings.btnContinue),
                  SizedBox(width: AppDimensions.paddingS),
                  Icon(Icons.arrow_forward, size: 20),
                ],
              ),
      ),
    );
  }

  /// Validador para campos requeridos
  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.validationRequired;
    }
    return null;
  }

  /// Maneja la acción de continuar
  Future<void> _onContinue() async {
    // Validar formulario
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // Crear documento localmente (sin llamada de red)
    final document = Document(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      storeId: _storeIdController.text.trim(),
      storeName: _storeNameController.text.trim(),
      municipality: _municipalityController.text.trim(),
      notes: _notesController.text.trim(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.msgDocumentCreated),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => CaptureScreen(document: document),
        ),
      );
    }
  }
}
