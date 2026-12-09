import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

// El mapa y la lista se abren a la vez y los dos piden la ubicación.
// Si se piden dos permisos a la vez, Android rechaza uno, así que aquí
// guardamos la petición en curso y los dos esperan la misma.
Future<LatLng?>? _peticionEnCurso;

// Devuelve la posición del usuario, o null si no se puede obtener.
Future<LatLng?> buscarUbicacion() {
  return _peticionEnCurso ??=
      _pedirUbicacion().whenComplete(() => _peticionEnCurso = null);
}

Future<LatLng?> _pedirUbicacion() async {
  try {
    // 1. ¿Está el GPS activado?
    if (!await Geolocator.isLocationServiceEnabled()) return null;

    // 2. ¿Tenemos permiso? Si no, lo pedimos.
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied ||
        permiso == LocationPermission.deniedForever) {
      return null;
    }

    // 3. Pedimos la posición (como mucho esperamos 15 segundos).
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(p.latitude, p.longitude);
  } catch (_) {
    // Si tarda demasiado, usamos la última posición conocida.
    try {
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }
}
