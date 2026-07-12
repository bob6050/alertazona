import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/reporte_model.dart';
import '../models/comentario_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  //  todos los reportes activos
Stream<List<ReporteModel>> getReportes() {
  return _db
      .collection('reportes')
      .where('estado', whereIn: ['activo', 'en_proceso'])
      .orderBy('fechaCreacion', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => ReporteModel.fromFirestore(d)).toList());
}

  // guardar nuevo reporte
  Future<void> crearReporte(ReporteModel reporte) async {
    await _db.collection('reportes').add(reporte.toMap());
  }

  // voto de nuevo usuario
  Future<void> votar(String reporteId, String userId) async {
    final votoRef = _db
        .collection('reportes')
        .doc(reporteId)
        .collection('votantes')
        .doc(userId);

    final votoExiste = await votoRef.get();
    if (votoExiste.exists) return; // Ya votó

    final batch = _db.batch();
    batch.set(votoRef, {'votadoEn': FieldValue.serverTimestamp()});
    batch.update(
      _db.collection('reportes').doc(reporteId),
      {'votos': FieldValue.increment(1)},
    );
    await batch.commit();
  }
  Future<void> marcarResuelto(String reporteId) async {
  await _db.collection('reportes').doc(reporteId).update({
    'estado': 'resuelto',
  });
}

// Stream de comentarios de un reporte
Stream<List<ComentarioModel>> getComentarios(String reporteId) {
  return _db
      .collection('reportes')
      .doc(reporteId)
      .collection('comentarios')
      .orderBy('fechaCreacion', descending: false)
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => ComentarioModel.fromFirestore(d)).toList());
}

// addcomment
Future<void> agregarComentario({
  required String reporteId,
  required ComentarioModel comentario,
}) async {
  await _db
      .collection('reportes')
      .doc(reporteId)
      .collection('comentarios')
      .add(comentario.toMap());
}

// delete comment, owner only
Future<void> eliminarComentario({
  required String reporteId,
  required String comentarioId,
}) async {
  await _db
      .collection('reportes')
      .doc(reporteId)
      .collection('comentarios')
      .doc(comentarioId)
      .delete();
}

  // reportes de usuario específico
Stream<List<ReporteModel>> getReportesPorUsuario(String userId) {
  return _db
      .collection('reportes')
      .where('userId', isEqualTo: userId)
      .orderBy('fechaCreacion', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => ReporteModel.fromFirestore(d)).toList());
  }

}

