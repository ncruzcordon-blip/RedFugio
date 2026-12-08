class Recurso {
  const Recurso({
    required this.nombre,
    required this.categoria,
    required this.direccion,
    required this.inicio,
    required this.fin,
    required this.distanciaKm,
  });

  factory Recurso.fromJson(Map<String, dynamic> json) {
    final distancia = double.tryParse('${json['distance_km']}');
    final categoria = (json['category'] as String?)?.trim();
    return Recurso(
      nombre: (json['title'] as String).trim(),
      categoria: categoria == null || categoria.isEmpty
          ? 'Sin categoría'
          : categoria,
      direccion: (json['address'] as String?)?.trim() ?? '',
      inicio: _minutos(json['schedule_start']),
      fin: _minutos(json['schedule_end']),
      distanciaKm: distancia != null && distancia.isFinite && distancia >= 0
          ? distancia
          : null,
    );
  }

  final String nombre;
  final String categoria;
  final String direccion;
  final int? inicio;
  final int? fin;
  final double? distanciaKm;

  bool? abiertoA(int minutos) {
    final desde = inicio;
    final hasta = fin;
    if (desde == null || hasta == null || desde == hasta) return null;
    if (desde < hasta) return minutos >= desde && minutos < hasta;
    return minutos >= desde || minutos < hasta;
  }

  static int? _minutos(Object? valor) {
    if (valor is! String) return null;
    final partes = valor.trim().split(':');
    if (partes.length < 2) return null;
    final horas = int.tryParse(partes[0]);
    final minutos = int.tryParse(partes[1]);
    if (horas == 24 && minutos == 0) return 1440;
    if (horas == null || horas < 0 || horas > 23) return null;
    if (minutos == null || minutos < 0 || minutos > 59) return null;
    return horas * 60 + minutos;
  }
}
