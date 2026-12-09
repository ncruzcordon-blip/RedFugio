import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

// Guarda en el móvil la última respuesta de la API (recursos, categorías)
// para poder enseñarla cuando no hay conexión (modo offline).
class CacheDatos {
  // Guardar los datos junto con la fecha en que se descargaron
  Future<void> guardar(String clave, List<Map<String, dynamic>> datos) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(clave, jsonEncode(datos));
      await prefs.setString('$clave-fecha', DateTime.now().toIso8601String());
    } catch (_) {
      // Si no se puede guardar, la app sigue funcionando igual.
    }
  }

  // Leer los datos guardados (null si nunca se guardó nada)
  Future<({List<Map<String, dynamic>> datos, DateTime fecha})?> leer(
    String clave,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final texto = prefs.getString(clave);
      final fecha = DateTime.tryParse(prefs.getString('$clave-fecha') ?? '');
      if (texto == null || fecha == null) return null;
      final datos = (jsonDecode(texto) as List).cast<Map<String, dynamic>>();
      return (datos: datos, fecha: fecha);
    } catch (_) {
      return null;
    }
  }
}
