import 'package:cloud_firestore/cloud_firestore.dart';

class ComentarioModel {
  final String id;
  final String userId;
  final String userNombre;
  final String userFoto;
  final String texto;
  final DateTime fechaCreacion;

  ComentarioModel({
    required this.id,
    required this.userId,
    required this.userNombre,
    required this.userFoto,
    required this.texto,
    required this.fechaCreacion,
  });

  factory ComentarioModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ComentarioModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      userNombre: data['userNombre'] ?? 'Anónimo',
      userFoto: data['userFoto'] ?? '',
      texto: data['texto'] ?? '',
      fechaCreacion: (data['fechaCreacion'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'userNombre': userNombre,
        'userFoto': userFoto,
        'texto': texto,
        'fechaCreacion': Timestamp.fromDate(fechaCreacion),
      };
}