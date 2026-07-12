import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/cloudinary_service.dart';
import '../models/reporte_model.dart';
import '../widgets/avatar_usuario.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen>
    with SingleTickerProviderStateMixin {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _nombreCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late TabController _tabController;

  bool _editando = false;
  bool _guardando = false;

  User get _usuario => _authService.currentUser!;
  bool get _esGoogle =>
      _usuario.providerData.any((p) => p.providerId == 'google.com');

  static const Map<String, IconData> _iconosCategorias = {
    'bache': Icons.warning_amber_rounded,
    'cable': Icons.electric_bolt_rounded,
    'basura': Icons.delete_outline_rounded,
    'inseguridad': Icons.security_rounded,
    'otro': Icons.report_problem_rounded,
  };

  static const Map<String, Color> _coloresCategorias = {
    'bache': Color(0xFFE8593C),
    'cable': Color(0xFFF2A623),
    'basura': Color(0xFF1D9E75),
    'inseguridad': Color(0xFF534AB7),
    'otro': Color(0xFF888780),
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _nombreCtrl.text = _usuario.displayName ?? '';
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nombreCtrl.dispose();
    super.dispose();
  }

  Future<void> _cambiarFoto() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;

    setState(() => _guardando = true);
    try {
      final url = await CloudinaryService.subirFotoPerfil(
          File(picked.path), _usuario.uid);
      if (url == null) throw Exception('No se pudo subir la foto');
      await _usuario.updatePhotoURL(url);
      await _usuario.reload();
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto actualizada')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _guardarNombre() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await _usuario.updateDisplayName(_nombreCtrl.text.trim());
      await _usuario.reload();
      setState(() => _editando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nombre actualizado')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Color _colorCategoria(String cat) =>
      _coloresCategorias[cat] ?? const Color(0xFF888780);

  IconData _iconoCategoria(String cat) =>
      _iconosCategorias[cat] ?? Icons.report_problem_rounded;

  String _labelCategoria(String cat) {
    const labels = {
      'bache': 'Bache',
      'cable': 'Cable caído',
      'basura': 'Basura',
      'inseguridad': 'Inseguridad',
      'otro': 'Otro',
    };
    return labels[cat] ?? 'Otro';
  }

  String _labelEstado(String estado) {
    const labels = {
      'activo': 'Activo',
      'en_proceso': 'En proceso',
      'resuelto': 'Resuelto',
    };
    return labels[estado] ?? estado;
  }

  Color _colorEstado(String estado) {
    const colores = {
      'activo': Color(0xFFE8593C),
      'en_proceso': Color(0xFFF2A623),
      'resuelto': Color(0xFF1D9E75),
    };
    return colores[estado] ?? const Color(0xFF888780);
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person_rounded), text: 'Información'),
            Tab(icon: Icon(Icons.report_rounded), text: 'Mis reportes'),
          ],
        ),
        actions: [
          if (!_esGoogle && !_editando)
            TextButton(
                onPressed: () => setState(() => _editando = true),
                child: const Text('Editar')),
          if (_editando)
            TextButton(
              onPressed: () => setState(() {
                _editando = false;
                _nombreCtrl.text = _usuario.displayName ?? '';
              }),
              child: const Text('Cancelar'),
            ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildInfo(color),
          _buildMisReportes(),
        ],
      ),
    );
  }

  // NFORMACIÓN
  Widget _buildInfo(ColorScheme color) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Avatar
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              AvatarUsuario(usuario: _usuario, radio: 52),
              if (!_esGoogle)
                GestureDetector(
                  onTap: _guardando ? null : _cambiarFoto,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: _guardando
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.camera_alt_rounded,
                            size: 14, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            _usuario.displayName ?? 'Sin nombre',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),

          // Badge proveedor
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: _esGoogle ? Colors.blue.shade50 : color.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _esGoogle
                      ? Icons.g_mobiledata_rounded
                      : Icons.email_rounded,
                  size: 16,
                  color: _esGoogle ? Colors.blue : color.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  _esGoogle ? 'Cuenta Google' : 'Cuenta con correo',
                  style: TextStyle(
                    fontSize: 12,
                    color: _esGoogle ? Colors.blue : color.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Formulario edición
          if (_editando) ...[
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nombreCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Nombre completo',
                      prefixIcon: const Icon(Icons.person_rounded),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      filled: true,
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 3)
                            ? 'Ingresá un nombre válido'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _guardando ? null : _guardarNombre,
                      child: _guardando
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Guardar cambios'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Info
          _InfoCard(children: [
            _InfoFila(
              icono: Icons.email_rounded,
              label: 'Correo',
              valor: _usuario.email ?? '-',
            ),
            const Divider(height: 1),
            _InfoFila(
              icono: Icons.verified_rounded,
              label: 'Correo verificado',
              valor: _usuario.emailVerified ? 'Sí' : 'No',
              colorValor: _usuario.emailVerified
                  ? const Color(0xFF1D9E75)
                  : Colors.orange,
            ),
            const Divider(height: 1),
            _InfoFila(
              icono: Icons.calendar_today_rounded,
              label: 'Miembro desde',
              valor: _formatearFecha(_usuario.metadata.creationTime),
            ),
            const Divider(height: 1),
            _InfoFila(
              icono: Icons.access_time_rounded,
              label: 'Último acceso',
              valor: _formatearFecha(_usuario.metadata.lastSignInTime),
            ),
          ]),
          const SizedBox(height: 24),

          // Cerrar sesión
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await _authService.signOut();
                if (mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.logout_rounded, color: Colors.red),
              label: const Text('Cerrar sesión',
                  style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: const BorderSide(color: Colors.red),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TAB MIS REPORTES
  Widget _buildMisReportes() {
    return StreamBuilder<List<ReporteModel>>(
      stream: _firestoreService.getReportesPorUsuario(_usuario.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final reportes = snapshot.data ?? [];

        if (reportes.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.report_off_rounded,
                    size: 64, color: Colors.grey.shade300),
                const SizedBox(height: 12),
                Text('Aún no tenés reportes',
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Tus reportes publicados aparecerán aquí',
                    style: TextStyle(
                        color: Colors.grey.shade400, fontSize: 13)),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: reportes.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = reportes[i];
            return _MiReporteCard(
              reporte: r,
              colorCategoria: _colorCategoria(r.categoria),
              iconoCategoria: _iconoCategoria(r.categoria),
              labelCategoria: _labelCategoria(r.categoria),
              labelEstado: _labelEstado(r.estado),
              colorEstado: _colorEstado(r.estado),
              onMarcarResuelto: r.estado != 'resuelto'
                  ? () => _marcarResuelto(r)
                  : null,
            );
          },
        );
      },
    );
  }

  Future<void> _marcarResuelto(ReporteModel reporte) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Marcar como resuelto?'),
        content: const Text(
            'Esto indicará a la comunidad que el problema fue atendido.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar')),
        ],
      ),
    );

    if (confirmar != true) return;

    await _firestoreService.marcarResuelto(reporte.id);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reporte marcado como resuelto ✓')),
      );
    }
  }

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) return '-';
    return DateFormat('dd/MM/yyyy').format(fecha);
  }
}

//  Card de reporte propio
class _MiReporteCard extends StatelessWidget {
  final ReporteModel reporte;
  final Color colorCategoria;
  final IconData iconoCategoria;
  final String labelCategoria;
  final String labelEstado;
  final Color colorEstado;
  final VoidCallback? onMarcarResuelto;

  const _MiReporteCard({
    required this.reporte,
    required this.colorCategoria,
    required this.iconoCategoria,
    required this.labelCategoria,
    required this.labelEstado,
    required this.colorEstado,
    this.onMarcarResuelto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorCategoria.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(iconoCategoria, color: colorCategoria, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(labelCategoria,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorCategoria,
                            fontSize: 13)),
                    Text(reporte.direccion,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorEstado.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(labelEstado,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: colorEstado)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(reporte.descripcion,
              maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),

          // Foto miniatura
          if (reporte.fotoUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                reporte.fotoUrl!,
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.thumb_up_rounded,
                  size: 14, color: Colors.grey.shade400),
              const SizedBox(width: 4),
              Text('${reporte.votos} votos',
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade500)),
              const Spacer(),
              Text(
                DateFormat('dd/MM/yyyy').format(reporte.fechaCreacion),
                style:
                    TextStyle(fontSize: 12, color: Colors.grey.shade400),
              ),
            ],
          ),

          // marcar resuelto
          if (onMarcarResuelto != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onMarcarResuelto,
                icon: const Icon(Icons.check_circle_outline_rounded,
                    size: 18),
                label: const Text('Marcar como resuelto'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1D9E75),
                  side: const BorderSide(color: Color(0xFF1D9E75)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Widgets auxiliares 
class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoFila extends StatelessWidget {
  final IconData icono;
  final String label;
  final String valor;
  final Color? colorValor;

  const _InfoFila({
    required this.icono,
    required this.label,
    required this.valor,
    this.colorValor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icono, size: 18, color: Colors.grey.shade500),
          const SizedBox(width: 12),
          Text(label,
              style:
                  TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          const Spacer(),
          Text(valor,
              style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: colorValor)),
        ],
      ),
    );
  }
}