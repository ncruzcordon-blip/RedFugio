// Modelo de un recurso devuelto por GET /resources (API v2.0):
// { id, title, category, address, latitude, longitude, schedule_start,
//   schedule_end, available_spots, is_emergency, image_url, distance_km }
class ResourceModel {
  final int id;
  final String title;
  final String category;
  final String address;
  final double? latitud;
  final double? longitud;
  final String scheduleStart; // Texto original de la API, p. ej. "08:00:00"
  final String scheduleEnd;
  final int? startMinutes; // Hora de apertura en minutos desde las 00:00
  final int? endMinutes; // Hora de cierre en minutos desde las 00:00
  final int? availableSpots; // Puede venir null si no aplica en ese recurso
  final bool isEmergency;
  final String? imageUrl; // Puede venir null si no tiene imagen
  final double? distanceKm; // Solo viene si se envía la posición (lat/lng)

  const ResourceModel({
    required this.id,
    required this.title,
    required this.category,
    required this.address,
    this.latitud,
    this.longitud,
    this.scheduleStart = '',
    this.scheduleEnd = '',
    this.startMinutes,
    this.endMinutes,
    this.availableSpots,
    this.isEmergency = false,
    this.imageUrl,
    this.distanceKm,
  });

  factory ResourceModel.fromJson(Map<String, dynamic> json) {
    final category = (json['category'] as String?)?.trim();
    final scheduleStart = (json['schedule_start'] as String?)?.trim() ?? '';
    final scheduleEnd = (json['schedule_end'] as String?)?.trim() ?? '';
    final distance = double.tryParse('${json['distance_km']}');
    final imageUrl = (json['image_url'] as String?)?.trim();

    return ResourceModel(
      id: int.tryParse('${json['id']}') ?? 0,
      title: (json['title'] as String?)?.trim() ?? '',
      category: category == null || category.isEmpty
          ? 'Sin categoría'
          : category,
      address: (json['address'] as String?)?.trim() ?? '',
      // tryParse evita fallos si la API devuelve los números como String o int
      latitud: double.tryParse('${json['latitude']}'),
      longitud: double.tryParse('${json['longitude']}'),
      scheduleStart: scheduleStart,
      scheduleEnd: scheduleEnd,
      startMinutes: _minutos(scheduleStart),
      endMinutes: _minutos(scheduleEnd),
      availableSpots: int.tryParse('${json['available_spots']}'),
      // En MySQL/Laravel tinyint suele llegar como 1/0 o true/false
      isEmergency: json['is_emergency'] == 1 ||
          json['is_emergency'] == true ||
          json['is_emergency'] == '1',
      imageUrl: imageUrl == null || imageUrl.isEmpty ? null : imageUrl,
      distanceKm: distance != null && distance.isFinite && distance >= 0
          ? distance
          : null,
    );
  }

  /// Indica si el recurso está abierto a una hora dada (minutos desde las
  /// 00:00). Tiene en cuenta horarios que pasan la medianoche (20:00-08:00).
  /// Devuelve null si el horario no se conoce.
  bool? isOpenAt(int minutos) {
    final desde = startMinutes;
    final hasta = endMinutes;
    if (desde == null || hasta == null || desde == hasta) return null;
    if (desde < hasta) return minutos >= desde && minutos < hasta;
    return minutos >= desde || minutos < hasta;
  }

  static int? _minutos(String valor) {
    final partes = valor.split(':');
    if (partes.length < 2) return null;
    final horas = int.tryParse(partes[0]);
    final minutos = int.tryParse(partes[1]);
    if (horas == 24 && minutos == 0) return 1440;
    if (horas == null || horas < 0 || horas > 23) return null;
    if (minutos == null || minutos < 0 || minutos > 59) return null;
    return horas * 60 + minutos;
  }
}
