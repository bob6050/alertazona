import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // google Sign-In
  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      return await _auth.signInWithCredential(credential);
    } catch (e) {
      rethrow;
    }
  }

  //  Registro con email y contraseña 
  Future<UserCredential> registrar({
    required String nombre,
    required String email,
    required String password,
  }) async {
    final credencial = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    // Guardar nombre en el perfil de Firebase Auth
    await credencial.user?.updateDisplayName(nombre.trim());
    await credencial.user?.reload();

    return credencial;
  }

  //  Login con email y contraseña
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  //  Recuperar contraseña 
  Future<void> enviarResetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  //  Cerrar sesión 
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  //  Mensaje de error legible  
  static String mensajeError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Este correo ya está registrado.';
      case 'invalid-email':
        return 'El correo no es válido.';
      case 'weak-password':
        return 'La contraseña debe tener al menos 6 caracteres.';
      case 'user-not-found':
        return 'No existe una cuenta con ese correo.';
      case 'wrong-password':
        return 'Contraseña incorrecta.';
      case 'too-many-requests':
        return 'Demasiados intentos. Intentá más tarde.';
      case 'network-request-failed':
        return 'Sin conexión a internet.';
      default:
        return 'Ocurrió un error. Intentá de nuevo.';
    }
  }
}