import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/reporte_model.dart';
import 'nuevo_reporte_screen.dart';
import  '../widgets/avatar_usuario.dart';
import 'perfil_screen.dart';
import 'detalle_reporte_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  late TabController _tabController;

  LatLng _posicionActual = const LatLng(13.6929, -89.2182);
  bool _ubicacionObtenida = false;
  String? _filtroCategoria;
  String? _filtroMapa;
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
    _obtenerUbicacion();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

 Future<void> _obtenerUbicacion() async {
  // Verificar si el servicio de ubicación está habilitado
  final servicioHabilitado = await Geolocator.isLocationServiceEnabled();
  if (!servicioHabilitado) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Activá el GPS para ver tu ubicación en el mapa'),
          action: SnackBarAction(
            label: 'Configuración',
            onPressed: () => Geolocator.openLocationSettings(),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
    return;
  }

  // Verificar permisos
  LocationPermission permiso = await Geolocator.checkPermission();
  if (permiso == LocationPermission.denied) {
    permiso = await Geolocator.requestPermission();
    if (permiso == LocationPermission.denied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permiso de ubicación denegado'),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }
  }

  if (permiso == LocationPermission.deniedForever) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Permiso de ubicación bloqueado permanentemente'),
          action: SnackBarAction(
            label: 'Configuración',
            onPressed: () => Geolocator.openAppSettings(),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
    return;
  }

  // Obtener posición
  try {
    final pos = await Geolocator.getCurrentPosition();
    if (mounted) {
      setState(() {
        _posicionActual = LatLng(pos.latitude, pos.longitude);
        _ubicacionObtenida = true;
      });
      _mapController.move(_posicionActual, 15);
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo obtener la ubicación'),
          duration: Duration(seconds: 3),
        ),
      );
    }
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
    final usuario = _authService.currentUser;
    final color = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AlertaZona',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.map_rounded), text: 'Mapa'),
            Tab(icon: Icon(Icons.list_rounded), text: 'Reportes'),
          ],
        ),
       actions: [
  Padding(
    padding: const EdgeInsets.only(right: 4),
    child: AvatarUsuario(
      usuario: usuario!,
      radio: 16,
      onTap: _mostrarMenuUsuario,
    ),
  ),
  IconButton(
    icon: const Icon(Icons.logout_rounded),
    onPressed: () => _authService.signOut(),
    tooltip: 'Cerrar sesión',
  ),
],
      ),
      body: StreamBuilder<List<ReporteModel>>(
        stream: _firestoreService.getReportes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final reportes = snapshot.data ?? [];

          return TabBarView(
            controller: _tabController,
            children: [
              _buildMapa(reportes),
              _buildLista(reportes),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                NuevoReporteScreen(posicionInicial: _posicionActual),
          ),
        ),
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Reportar'),
      ),
    );
  }

  // AB MAPA 
  Widget _buildMapa(List<ReporteModel> reportes) {
  final categorias = ['bache', 'cable', 'basura', 'inseguridad', 'otro'];

  final reportesFiltrados = _filtroMapa == null
      ? reportes
      : reportes.where((r) => r.categoria == _filtroMapa).toList();

  return Stack(
    children: [
      // Mapa
      FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: _posicionActual,
          initialZoom: 14,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'sv.app.alertazona',
          ),
          if (_ubicacionObtenida)
            MarkerLayer(
              markers: [
                Marker(
                  point: _posicionActual,
                  width: 20,
                  height: 20,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.4),
                          blurRadius: 8,
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
          MarkerLayer(
            markers: reportesFiltrados.map((r) {
              return Marker(
                point: LatLng(r.lat, r.lng),
                width: 44,
                height: 44,
                child: GestureDetector(
                  onTap: () => _mostrarDetalleReporte(r),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _colorCategoria(r.categoria),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(
                      _iconoCategoria(r.categoria),
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),

      //  de filtro flotantes sobre el mapa
      Positioned(
        top: 12,
        left: 0,
        right: 0,
        child: SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              // Chip Todos
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('Todos'),
                  selected: _filtroMapa == null,
                  backgroundColor: Colors.white,
                  selectedColor: Colors.grey.shade800,
                  labelStyle: TextStyle(
                    color: _filtroMapa == null ? Colors.white : Colors.black,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _filtroMapa = null),
                  elevation: 2,
                ),
              ),
              ...categorias.map((cat) {
                final seleccionado = _filtroMapa == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: Icon(
                      _iconoCategoria(cat),
                      size: 15,
                      color: seleccionado
                          ? Colors.white
                          : _colorCategoria(cat),
                    ),
                    label: Text(
                      _labelCategoria(cat),
                      style: TextStyle(
                        fontSize: 12,
                        color: seleccionado ? Colors.white : Colors.black87,
                      ),
                    ),
                    selected: seleccionado,
                    selectedColor: _colorCategoria(cat),
                    backgroundColor: Colors.white,
                    onSelected: (_) =>
                        setState(() => _filtroMapa = cat),
                    elevation: 2,
                  ),
                );
              }),
            ],
          ),
        ),
      ),

      // contador de pins visibles
      Positioned(
        bottom: 90,
        right: 12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 6,
              )
            ],
          ),
          child: Text(
            '${reportesFiltrados.length} ${reportesFiltrados.length == 1 ? 'reporte' : 'reportes'}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    ],
  );
}

  // TAB LISTA
 Widget _buildLista(List<ReporteModel> reportes) {
  final categorias = ['bache', 'cable', 'basura', 'inseguridad', 'otro'];

  final reportesFiltrados = _filtroCategoria == null
      ? reportes
      : reportes.where((r) => r.categoria == _filtroCategoria).toList();

  return Column(
    children: [
      //Chips de filtro 
      SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            // Chip "Todos"
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: const Text('Todos'),
                selected: _filtroCategoria == null,
                onSelected: (_) =>
                    setState(() => _filtroCategoria = null),
              ),
            ),
            // Chips por categoría
            ...categorias.map((cat) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  avatar: Icon(
                    _iconoCategoria(cat),
                    size: 16,
                    color: _filtroCategoria == cat
                        ? Colors.white
                        : _colorCategoria(cat),
                  ),
                  label: Text(_labelCategoria(cat)),
                  selected: _filtroCategoria == cat,
                  selectedColor: _colorCategoria(cat),
                  labelStyle: TextStyle(
                    color: _filtroCategoria == cat
                        ? Colors.white
                        : null,
                  ),
                  onSelected: (_) =>
                      setState(() => _filtroCategoria = cat),
                ),
              );
            }),
          ],
        ),
      ),

      const Divider(height: 1),

      // Contador de resultados 
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Text(
              '${reportesFiltrados.length} ${reportesFiltrados.length == 1 ? 'reporte' : 'reportes'}',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (_filtroCategoria != null) ...[
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _filtroCategoria = null),
                child: Text(
                  'Limpiar filtro',
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),

      //  Lista
      Expanded(
        child: reportesFiltrados.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _filtroCategoria != null
                          ? _iconoCategoria(_filtroCategoria!)
                          : Icons.location_off_rounded,
                      size: 56,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _filtroCategoria != null
                          ? 'No hay reportes de ${_labelCategoria(_filtroCategoria!)}'
                          : 'No hay reportes aún',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 15),
                    ),
                    if (_filtroCategoria != null) ...[
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () =>
                            setState(() => _filtroCategoria = null),
                        child: const Text('Ver todos'),
                      ),
                    ],
                  ],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                itemCount: reportesFiltrados.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _ReporteCard(
                  reporte: reportesFiltrados[i],
                  colorCategoria:
                      _colorCategoria(reportesFiltrados[i].categoria),
                  iconoCategoria:
                      _iconoCategoria(reportesFiltrados[i].categoria),
                  labelCategoria:
                      _labelCategoria(reportesFiltrados[i].categoria),
                  labelEstado: _labelEstado(reportesFiltrados[i].estado),
                  colorEstado: _colorEstado(reportesFiltrados[i].estado),
                  onTap: () =>
                      _mostrarDetalleReporte(reportesFiltrados[i]),
                ),
              ),
      ),
    ],
  );
}

  //BOTTOM SHEET DETALLE

    void _mostrarDetalleReporte(ReporteModel r) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DetalleReporteScreen(reporte: r),
    ),
  );
}
  

  void _mostrarMenuUsuario() {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const PerfilScreen()),
  );
}
}

//  WIDGET CARD DE REPORTE 
class _ReporteCard extends StatelessWidget {
  final ReporteModel reporte;
  final Color colorCategoria;
  final IconData iconoCategoria;
  final String labelCategoria;
  final String labelEstado;
  final Color colorEstado;
  final VoidCallback onTap;

  const _ReporteCard({
    required this.reporte,
    required this.colorCategoria,
    required this.iconoCategoria,
    required this.labelCategoria,
    required this.labelEstado,
    required this.colorEstado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ícono categoría
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorCategoria.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(iconoCategoria, color: colorCategoria, size: 22),
              ),
              const SizedBox(width: 12),

              // Contenido
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          labelCategoria,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorCategoria,
                            fontSize: 13,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorEstado.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            labelEstado,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: colorEstado,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reporte.descripcion,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded,
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            reporte.direccion,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade500),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.thumb_up_rounded,
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 3),
                        Text(
                          '${reporte.votos}',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('dd/MM/yyyy HH:mm')
                          .format(reporte.fechaCreacion),
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade400),
                    ),
                  ],
                ),
              ),

              // foto miniatura si existe
              if (reporte.fotoUrl != null) ...[
                const SizedBox(width: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    reporte.fotoUrl!,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}