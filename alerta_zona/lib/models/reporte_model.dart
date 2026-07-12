import 'package:cloud_firestore/cloud_firestore.dart';

class ReporteModel {
  final String id;
  final String userId;
  final String userNombre;
  final String userFoto;
  final String categoria;
  final String descripcion;
  final String? fotoUrl;
  final double lat;
  final double lng;
  final String direccion;
  int votos;
  final String estado;
  final DateTime fechaCreacion;

  ReporteModel({
    required this.id,
    required this.userId,
    required this.userNombre,
    required this.userFoto,
    required this.categoria,
    required this.descripcion,
    this.fotoUrl,
    required this.lat,
    required this.lng,
    required this.direccion,
    required this.votos,
    required this.estado,
    required this.fechaCreacion,
  });

  factory ReporteModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReporteModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      userNombre: data['userNombre'] ?? 'Anónimo',
      userFoto: data['userFoto'] ?? '',
      categoria: data['categoria'] ?? 'otro',
      descripcion: data['descripcion'] ?? '',
      fotoUrl: data['fotoUrl'],
      lat: (data['lat'] ?? 0.0).toDouble(),
      lng: (data['lng'] ?? 0.0).toDouble(),
      direccion: data['direccion'] ?? '',
      votos: data['votos'] ?? 0,
      estado: data['estado'] ?? 'activo',
      fechaCreacion: (data['fechaCreacion'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userNombre': userNombre,
      'userFoto': userFoto,
      'categoria': categoria,
      'descripcion': descripcion,
      'fotoUrl': fotoUrl,
      'lat': lat,
      'lng': lng,
      'direccion': direccion,
      'votos': votos,
      'estado': estado,
      'fechaCreacion': Timestamp.fromDate(fechaCreacion),
    };
  }
}