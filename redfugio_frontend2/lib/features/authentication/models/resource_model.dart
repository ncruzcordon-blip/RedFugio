
class ResourceModel {
  final int id;
  final String title;
  final String category;
  final String address;
  final double latitud;
  final double longitud;
  final String scheduleStart;
  final String scheduleEnd;
  final int? availableSpots; // Puede venir null si no aplica en ese recurso
  final bool isEmergency;
  final String? imageUrl;    // Puede venir null si no tiene imagen
  final double? distanceKm;

  ResourceModel({
    required this.id,
    required this.title,
    required this.category, 
    required this.address,
    required this.latitud,
    required this.longitud,
    required this.scheduleStart,
    required this.scheduleEnd,
    this.availableSpots,
    required this.isEmergency,
    this.imageUrl,
    this.distanceKm,
  });

   factory ResourceModel.fromJson(Map<String, dynamic> json){
    return ResourceModel( 
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      title: json['title'] ?? '',
      category: json['category'] ?? '',
      address: json['address'] ?? '',
      // double.tryParse evita fallos si la API devuelve decimales como String o int
      latitud: double.tryParse(json['latitude'].toString()) ?? 0.0,
      longitud: double.tryParse(json['longitude'].toString()) ?? 0.0,
      scheduleStart: json['schedule_start'] ?? '',
      scheduleEnd: json['schedule_end'] ?? '',
      availableSpots: json['available_spots'] != null
          ? int.tryParse(json['available_spots'].toString())
          : null,
      // En MySQL/Laravel tinyint(4) suele llegar como 1/0 o true/false
      isEmergency: json['is_emergency'] == 1 || json['is_emergency'] == true,
      imageUrl: json['image_url'],
      distanceKm: json['distance_km'] != null
          ? double.tryParse(json['distance_km'].toString())
          : null,
      );
  }
}