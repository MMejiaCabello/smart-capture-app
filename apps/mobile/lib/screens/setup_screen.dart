import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/local.dart';
import '../utils/constants.dart';
import 'home_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  List<Local> _locales = [];
  List<Local> _filtrados = [];
  Local? _seleccionado;
  bool _cargando = true;
  final TextEditingController _busquedaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarLocales();
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarLocales() async {
    final lista = await Local.cargarDesdeAssets();
    setState(() {
      _locales = lista;
      _filtrados = lista;
      _cargando = false;
    });
  }

  void _filtrar(String texto) {
    final q = texto.toLowerCase();
    setState(() {
      _filtrados = _locales.where((l) {
        return l.codigoLocal.toLowerCase().contains(q) ||
            l.nombreLocal.toLowerCase().contains(q) ||
            l.distrito.toLowerCase().contains(q) ||
            l.ruc.toLowerCase().contains(q);
      }).toList();
    });
  }

  Future<void> _guardarYContinuar() async {
    if (_seleccionado == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'local_configurado', jsonEncode(_seleccionado!.toJson()));
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildBuscador(),
            Expanded(child: _cargando ? _buildCargando() : _buildLista()),
            _buildBotonConfirmar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: const BoxDecoration(
        color: AppColors.primary,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.store_outlined, color: Colors.white, size: 40),
          const SizedBox(height: AppDimensions.paddingM),
          const Text(
            'Configuración Inicial',
            style: TextStyle(
              color: Colors.white,
              fontSize: AppDimensions.fontSizeXXL,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingS),
          Text(
            'Selecciona el local donde está instalada esta aplicación.',
            style: TextStyle(
              color: Colors.white.withAlpha(220),
              fontSize: AppDimensions.fontSizeM,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuscador() {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      child: TextField(
        controller: _busquedaCtrl,
        onChanged: _filtrar,
        decoration: InputDecoration(
          hintText: 'Buscar por código, nombre o distrito...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _busquedaCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _busquedaCtrl.clear();
                    _filtrar('');
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildCargando() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildLista() {
    if (_filtrados.isEmpty) {
      return const Center(
        child: Text(
          'No se encontraron locales',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    // Agrupar por RUC
    final Map<String, List<Local>> porRuc = {};
    for (final local in _filtrados) {
      porRuc.putIfAbsent(local.ruc, () => []).add(local);
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
      children: porRuc.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: AppDimensions.paddingS),
              child: Text(
                entry.key,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  fontSize: AppDimensions.fontSizeS,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            ...entry.value.map((local) => _buildLocalCard(local)),
            const SizedBox(height: AppDimensions.paddingS),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildLocalCard(Local local) {
    final seleccionado = _seleccionado?.codigoLocal == local.codigoLocal;
    return Card(
      margin: const EdgeInsets.only(bottom: AppDimensions.paddingS),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        side: BorderSide(
          color: seleccionado ? AppColors.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        onTap: () => setState(() => _seleccionado = local),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: seleccionado
                      ? AppColors.primary
                      : AppColors.primary.withAlpha(25),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Center(
                  child: Text(
                    local.codigoLocal,
                    style: TextStyle(
                      color: seleccionado ? Colors.white : AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.paddingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      local.nombreLocal,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: AppDimensions.fontSizeM,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${local.distrito} · ${local.formato}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppDimensions.fontSizeS,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Resp: ${local.responsable}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppDimensions.fontSizeS,
                      ),
                    ),
                  ],
                ),
              ),
              if (seleccionado)
                const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBotonConfirmar() {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _seleccionado != null ? _guardarYContinuar : null,
          icon: const Icon(Icons.check),
          label: Text(
            _seleccionado != null
                ? 'Confirmar: ${_seleccionado!.nombreLocal}'
                : 'Selecciona un local para continuar',
          ),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.textSecondary.withAlpha(80),
          ),
        ),
      ),
    );
  }
}
