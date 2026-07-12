import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AvatarUsuario extends StatelessWidget {
  final User usuario;
  final double radio;
  final VoidCallback? onTap;

  const AvatarUsuario({
    super.key,
    required this.usuario,
    this.radio = 16,
    this.onTap,
  });

  // obtiene las iniciales del nombre
  String get _iniciales {
    final nombre = usuario.displayName ?? usuario.email ?? '?';
    final partes = nombre.trim().split(' ');
    if (partes.length >= 2) {
      return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
    }
    return nombre[0].toUpperCase();
  }

  
  Color get _colorFondo {
    const colores = [
      Color(0xFFE8593C),
      Color(0xFF534AB7),
      Color(0xFF1D9E75),
      Color(0xFFF2A623),
      Color(0xFF2196F3),
      Color(0xFFE91E63),
    ];
    final indice = (usuario.displayName ?? usuario.email ?? '').length % colores.length;
    return colores[indice];
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        radius: radio,
        backgroundColor: usuario.photoURL != null ? Colors.transparent : _colorFondo,
        backgroundImage: usuario.photoURL != null
            ? NetworkImage(usuario.photoURL!)
            : null,
        child: usuario.photoURL == null
            ? Text(
                _iniciales,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: radio * 0.75,
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
      ),
    );
  }
}