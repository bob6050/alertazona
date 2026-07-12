import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/nominatim_service.dart';
import '../models/reporte_model.dart';
import '../services/cloudinary_service.dart';

class NuevoReporteScreen extends StatefulWidget {
  final LatLng posicionInicial;
  const NuevoReporteScreen({super.key, required this.posicionInicial});

  @override
  State<NuevoReporteScreen> createState() => _NuevoReporteScreenState();
}

class _NuevoReporteScreenState extends State<NuevoReporteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descripcionCtrl = TextEditingController();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  String _categoriaSeleccionada = 'bache';
  File? _imagenSeleccionada;
  bool _guardando = false;
  String _direccionObtenida = 'Obteniendo dirección...';

  static const List<Map<String, dynamic>> _categorias = [
    {'valor': 'bache', 'label': 'Bache', 'icono': Icons.warning_amber_rounded},
    {'valor': 'cable', 'label': 'Cable caído', 'icono': Icons.electric_bolt_rounded},
    {'valor': 'basura', 'label': 'Basura', 'icono': Icons.delete_outline_rounded},
    {'valor': 'inseguridad', 'label': 'Inseguridad', 'icono': Icons.security_rounded},
    {'valor': 'otro', 'label': 'Otro', 'icono': Icons.report_problem_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _cargarDireccion();
  }

  Future<void> _cargarDireccion() async {
  final dir = await NominatimService.reversGeocode(
    widget.posicionInicial.latitude,
    widget.posicionInicial.longitude,
  );
  if (mounted) setState(() => _direccionObtenida = dir);
}

 Future<void> _seleccionarImagen() async {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: const Text('Tomar foto'),
              subtitle: const Text('Usar la cámara del dispositivo'),
              onTap: () async {
                Navigator.pop(context);
                await _tomarFoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.photo_library_rounded,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
              title: const Text('Elegir de galería'),
              subtitle: const Text('Seleccionar desde el almacenamiento'),
              onTap: () async {
                Navigator.pop(context);
                await _tomarFoto(ImageSource.gallery);
              },
            ),
            if (_imagenSeleccionada != null)
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.delete_outline_rounded,
                      color: Colors.red.shade400),
                ),
                title: const Text('Quitar foto'),
                subtitle: const Text('Eliminar la imagen seleccionada'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _imagenSeleccionada = null);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _tomarFoto(ImageSource fuente) async {
  final picker = ImagePicker();
  final picked = await picker.pickImage(
    source: fuente,
    imageQuality: 70,
  );
  if (picked != null) {
    setState(() => _imagenSeleccionada = File(picked.path));
  }
  }

  Future<String?> _subirImagen(File imagen) async {
  return await CloudinaryService.subirImagen(imagen);
}

  Future<void> _guardarReporte() async {
  if (!_formKey.currentState!.validate()) return;
  setState(() => _guardando = true);

  try {
    final usuario = _authService.currentUser!;
    String? fotoUrl;

    if (_imagenSeleccionada != null) {
      fotoUrl = await CloudinaryService.subirImagen(_imagenSeleccionada!);
      if (fotoUrl == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo subir la foto, el reporte se guardará sin imagen'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }

    final reporte = ReporteModel(
      id: '',
      userId: usuario.uid,
      userNombre: usuario.displayName ?? 'Anónimo',
      userFoto: usuario.photoURL ?? '',
      categoria: _categoriaSeleccionada,
      descripcion: _descripcionCtrl.text.trim(),
      fotoUrl: fotoUrl,
      lat: widget.posicionInicial.latitude,
      lng: widget.posicionInicial.longitude,
      direccion: _direccionObtenida,
      votos: 0,
      estado: 'activo',
      fechaCreacion: DateTime.now(),
    );

    await _firestoreService.crearReporte(reporte);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Reporte publicado!')),
      );
      Navigator.pop(context);
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  } finally {
    if (mounted) setState(() => _guardando = false);
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo reporte')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Dirección detectada
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_rounded, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _direccionObtenida,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Categoría
              const Text(
                'Categoría',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categorias.map((cat) {
                  final seleccionado = _categoriaSeleccionada == cat['valor'];
                  return ChoiceChip(
                    label: Text(cat['label']),
                    avatar: Icon(cat['icono'], size: 16),
                    selected: seleccionado,
                    onSelected: (_) => setState(
                        () => _categoriaSeleccionada = cat['valor']),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Descripción
              const Text(
                'Descripción',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descripcionCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Describí el problema brevemente...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'Agregá una descripción'
                        : null,
              ),
              const SizedBox(height: 20),

              // Foto
              const Text(
                'Foto (opcional)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _seleccionarImagen,
               child: _imagenSeleccionada != null
    ? Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              _imagenSeleccionada!,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.edit_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      )
    : Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_a_photo_rounded,
              size: 36, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text(
            'Agregar foto',
            style: TextStyle(color: Colors.grey.shade500),
          ),
          const SizedBox(height: 4),
          Text(
            'Cámara o galería',
            style: TextStyle(
                fontSize: 12, color: Colors.grey.shade400),
          ),
        ],
      ),
              ),
              const SizedBox(height: 28),

              // Botón guardar
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _guardando ? null : _guardarReporte,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _guardando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Publicar reporte',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}