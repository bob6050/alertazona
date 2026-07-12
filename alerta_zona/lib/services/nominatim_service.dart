import 'dart:convert';
import 'package:http/http.dart' as http;

class NominatimService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org';

  // convierte coordenadas GPS en nombre de dirección legible
  static Future<String> reversGeocode(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        '$_baseUrl/reverse?lat=$lat&lon=$lng&format=json&addressdetails=1',
      );

      final response = await http.get(
        uri,
        headers: {
          //  User-Agent identificado
          'User-Agent': 'AlertaZona/1.0 (alertazona@app.sv)',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['address'] as Map<String, dynamic>;

        // construir dirección legible priorizando campos más específicos
        final calle = address['road'] ??
            address['pedestrian'] ??
            address['neighbourhood'] ??
            '';
        final colonia = address['suburb'] ??
            address['quarter'] ??
            address['village'] ??
            '';
        final municipio = address['city'] ??
            address['town'] ??
            address['municipality'] ??
            '';

        final partes = [calle, colonia, municipio]
            .where((p) => p.isNotEmpty)
            .toList();

        return partes.isNotEmpty
            ? partes.join(', ')
            : data['display_name'] ?? 'Ubicación desconocida';
      }
    } catch (e) {
      return 'No se pudo obtener la dirección';
    }
    return 'Ubicación desconocida';
  }
}