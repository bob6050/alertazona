import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CloudinaryService {
  static String get _cloudName => dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  static String get _uploadPreset => dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';
  
  static const String _baseUrl = 'https://api.cloudinary.com/v1_1';

  /// sube una imagen y devuelve la URL pública
  static Future<String?> subirImagen(File imagen) async {
    try {
      final uri = Uri.parse('$_baseUrl/$_cloudName/image/upload');

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..fields['folder'] = 'alertazona/reportes'
        ..files.add(
          await http.MultipartFile.fromPath('file', imagen.path),
        );

      final response = await request.send();
      final body = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = json.decode(body);
        return data['secure_url'] as String;
      } else {
        print('Cloudinary error: $body');
        return null;
      }
    } catch (e) {
      print('Error subiendo imagen: $e');
      return null;
    }
  }

  /// sube foto de perfil con id del usuario como public_id
  static Future<String?> subirFotoPerfil(File imagen, String userId) async {
    try {
      final uri = Uri.parse('$_baseUrl/$_cloudName/image/upload');

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..fields['folder'] = 'alertazona/perfiles'
        ..fields['public_id'] = userId  // sobreescribe la foto anterior
        ..files.add(
          await http.MultipartFile.fromPath('file', imagen.path),
        );

      final response = await request.send();
      final body = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = json.decode(body);
        return data['secure_url'] as String;
      }
      return null;
    } catch (e) {
      print('Error subiendo foto de perfil: $e');
      return null;
    }
  }
}