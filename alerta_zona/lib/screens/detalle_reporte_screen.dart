import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/reporte_model.dart';
import '../models/comentario_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/avatar_usuario.dart';

class DetalleReporteScreen extends StatefulWidget {
  final ReporteModel reporte;

  const DetalleReporteScreen({super.key, required this.reporte});

  @override
  State<DetalleReporteScreen> createState() => _DetalleReporteScreenState();
}

class _DetalleReporteScreenState extends State<DetalleReporteScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _comentarioCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _enviando = false;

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

  static const Map<String, String> _labelsCategorias = {
    'bache': 'Bache',
    'cable': 'Cable caído',
    'basura': 'Basura',
    'inseguridad': 'Inseguridad',
    'otro': 'Otro',
  };

  static const Map<String, String> _labelsEstado = {
    'activo': 'Activo',
    'en_proceso': 'En proceso',
    'resuelto': 'Resuelto',
  };

  static const Map<String, Color> _coloresEstado = {
    'activo': Color(0xFFE8593C),
    'en_proceso': Color(0xFFF2A623),
    'resuelto': Color(0xFF1D9E75),
  };

  Color get _colorCategoria =>
      _coloresCategorias[widget.reporte.categoria] ?? const Color(0xFF888780);

  IconData get _iconoCategoria =>
      _iconosCategorias[widget.reporte.categoria] ??
      Icons.report_problem_rounded;

  String get _labelCategoria =>
      _labelsCategorias[widget.reporte.categoria] ?? 'Otro';

  Color get _colorEstado =>
      _coloresEstado[widget.reporte.estado] ?? const Color(0xFF888780);

  String get _labelEstado =>
      _labelsEstado[widget.reporte.estado] ?? widget.reporte.estado;

  @override
  void dispose() {
    _comentarioCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviarComentario() async {
    final texto = _comentarioCtrl.text.trim();
    if (texto.isEmpty) return;

    setState(() => _enviando = true);
    try {
      final usuario = _authService.currentUser!;
      final comentario = ComentarioModel(
        id: '',
        userId: usuario.uid,
        userNombre: usuario.displayName ?? 'Anónimo',
        userFoto: usuario.photoURL ?? '',
        texto: texto,
        fechaCreacion: DateTime.now(),
      );

      await _firestoreService.agregarComentario(
        reporteId: widget.reporte.id,
        comentario: comentario,
      );

      _comentarioCtrl.clear();

      // scroll al final después de enviar
      await Future.delayed(const Duration(milliseconds: 300));
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _votar() async {
    await _firestoreService.votar(
      widget.reporte.id,
      _authService.currentUser!.uid,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Gracias por confirmar el reporte!'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmarEliminarComentario(ComentarioModel c) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Eliminar comentario?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await _firestoreService.eliminarComentario(
      reporteId: widget.reporte.id,
      comentarioId: c.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = _authService.currentUser!;
    final color = Theme.of(context).colorScheme;

    return Scaffold(
       resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(_labelCategoria),
      ),
      body: Column(
        children: [
          // ontenido principal scrolleable
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [

                // Header del reporte
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _colorCategoria.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_iconoCategoria,
                          color: _colorCategoria, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _labelCategoria,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _colorCategoria,
                            ),
                          ),
                          Text(
                            widget.reporte.direccion,
                            style: TextStyle(
                                color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _colorEstado.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _labelEstado,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _colorEstado,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Descripción
                Text(widget.reporte.descripcion,
                    style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 12),

                // Foto
                if (widget.reporte.fotoUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      widget.reporte.fotoUrl!,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: 12),

                // Info usuario y fecha
                Row(
                  children: [
                    if (widget.reporte.userFoto.isNotEmpty)
                      CircleAvatar(
                        radius: 14,
                        backgroundImage:
                            NetworkImage(widget.reporte.userFoto),
                      )
                    else
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: _colorCategoria,
                        child: Text(
                          widget.reporte.userNombre.isNotEmpty
                              ? widget.reporte.userNombre[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Text(widget.reporte.userNombre,
                        style: const TextStyle(
                            fontWeight: FontWeight.w500, fontSize: 13)),
                    const Spacer(),
                    Text(
                      DateFormat('dd/MM/yyyy HH:mm')
                          .format(widget.reporte.fechaCreacion),
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade500),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Botón votar
                OutlinedButton.icon(
                  onPressed: _votar,
                  icon: const Icon(Icons.thumb_up_rounded, size: 18),
                  label: Text(
                    '${widget.reporte.votos} ${widget.reporte.votos == 1 ? 'confirmación' : 'confirmaciones'} · Yo también lo vi',
                  ),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 24),

                // Sección comentarios
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: const Row(
                    children: [
                      Icon(Icons.chat_bubble_outline_rounded, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Comentarios',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                StreamBuilder<List<ComentarioModel>>(
                  stream: _firestoreService
                      .getComentarios(widget.reporte.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator());
                    }

                    final comentarios = snapshot.data ?? [];

                    if (comentarios.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.chat_bubble_outline_rounded,
                                size: 36, color: Colors.grey.shade300),
                            const SizedBox(height: 8),
                            Text(
                              'Sé el primero en comentar',
                              style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: comentarios.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final c = comentarios[i];
                        final esMio = c.userId == usuario.uid;

                        return _ComentarioCard(
                          comentario: c,
                          esMio: esMio,
                          onEliminar: esMio
                              ? () => _confirmarEliminarComentario(c)
                              : null,
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),

          // Campo de comentario fijo abajo 
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 10,
              bottom: MediaQuery.of(context).viewInsets.bottom + 10,
            ),
            decoration: BoxDecoration(
              color: color.surface,
              border: Border(
                  top: BorderSide(color: Colors.grey.shade200)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                AvatarUsuario(usuario: usuario, radio: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _comentarioCtrl,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Escribí un comentario...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _enviando
                    ? const SizedBox(
                        width: 36,
                        height: 36,
                        child:
                            CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton.filled(
                        onPressed: _enviarComentario,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        style: IconButton.styleFrom(
                          backgroundColor: color.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Card de comentario
class _ComentarioCard extends StatelessWidget {
  final ComentarioModel comentario;
  final bool esMio;
  final VoidCallback? onEliminar;

  const _ComentarioCard({
    required this.comentario,
    required this.esMio,
    this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Avatar
        comentario.userFoto.isNotEmpty
            ? CircleAvatar(
                radius: 16,
                backgroundImage: NetworkImage(comentario.userFoto),
              )
            : CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFFE8593C),
                child: Text(
                  comentario.userNombre.isNotEmpty
                      ? comentario.userNombre[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold),
                ),
              ),
        const SizedBox(width: 10),

        // Burbuja
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: esMio
                      ? const Color(0xFFE8593C).withOpacity(0.08)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16).copyWith(
                    topLeft: const Radius.circular(4),
                  ),
                  border: esMio
                      ? Border.all(
                          color: const Color(0xFFE8593C).withOpacity(0.2))
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          esMio ? 'Tú' : comentario.userNombre,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: esMio
                                ? const Color(0xFFE8593C)
                                : Colors.grey.shade700,
                          ),
                        ),
                        const Spacer(),
                        if (onEliminar != null)
                          GestureDetector(
                            onTap: onEliminar,
                            child: Icon(Icons.close_rounded,
                                size: 16,
                                color: Colors.grey.shade400),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(comentario.texto,
                        style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  DateFormat('dd/MM HH:mm')
                      .format(comentario.fechaCreacion),
                  style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade400),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}