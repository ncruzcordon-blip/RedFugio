import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:redfugio_frontend2/core/ubicacion.dart';
import 'package:latlong2/latlong.dart';
import 'package:redfugio_frontend2/features/authentication/models/resource_model.dart';
import 'package:redfugio_frontend2/features/authentication/services/api_service.dart';

import 'categoria_recurso.dart';
import 'listado.dart';

// Pantalla "Mapa": mapa de OpenStreetMap con un marcador por recurso.
// Al pulsar un marcador aparece abajo su tarjeta resumen.
class MapaRecursos extends StatefulWidget {
  const MapaRecursos({
    super.key,
    required this.token,
    required this.cerrarSesion,
  });

  final String token;
  final VoidCallback cerrarSesion;

  @override
  State<MapaRecursos> createState() => _MapaRecursosState();
}

class _MapaRecursosState extends State<MapaRecursos> {
  final _api = ApiService();
  final _controladorMapa = MapController();

  LatLng? _miPosicion; // null si el usuario no da permiso de ubicación
  List<ResourceModel> _recursos = [];
  ResourceModel? _seleccionado; // recurso cuya tarjeta se muestra abajo
  double _radioKm = 25; // 0 = todos, sin límite de distancia
  Timer? _temporizador; // actualiza el mapa cada 30 segundos
  bool _cargando = true;
  bool _hayError = false;
  bool _buscandoUbicacion = true; // al abrir, esperamos la ubicación
  bool _mapaListo = false; // el mapa ya se ha dibujado

  // Botones + y −: acercar o alejar un nivel de zoom.
  void _zoom(double cambio) {
    final camara = _controladorMapa.camera;
    _controladorMapa.move(camara.center, (camara.zoom + cambio).clamp(3, 18));
  }

  @override
  void initState() {
    super.initState();
    _cargar();
    // Cada 30 s volvemos a pedir los recursos: así una entidad recién
    // creada aparece en el mapa sin tener que reiniciar la app.
    _temporizador = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _cargarRecursos(),
    );
  }

  @override
  void dispose() {
    _temporizador?.cancel(); // paramos el temporizador al salir
    super.dispose();
  }

  // 1. Busca la ubicación y centra el mapa en ella.
  // 2. Pide los recursos a la API y los pinta.
  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _hayError = false;
      _seleccionado = null;
    });

    final posicion = await buscarUbicacion();
    if (!mounted) return;
    setState(() {
      _miPosicion = posicion;
      _buscandoUbicacion = false;
    });
    // La primera vez el mapa se crea ya centrado en ti; las demás lo movemos.
    if (posicion != null && _mapaListo) _controladorMapa.move(posicion, 14);

    await _cargarRecursos();
  }

  // Pide a la API todos los recursos/entidades cercanos y los pinta.
  Future<void> _cargarRecursos() async {
    final posicion = _miPosicion;
    try {
      final recursos = await _api.getResources(
        widget.token,
        posicion: posicion == null
            ? null
            : (latitud: posicion.latitude, longitud: posicion.longitude),
        radioKm: _radioKm == 0 ? null : _radioKm,
      );
      // Solo se pueden pintar los que tienen coordenadas.
      _recursos = recursos
          .where((r) => r.latitud != null && r.longitud != null)
          .toList();
      _hayError = false;
    } catch (_) {
      _hayError = true;
    }
    if (!mounted) return;
    setState(() => _cargando = false);
  }

  // Ventana con todos los datos del recurso.
  void verDetalle(ResourceModel r) {
    String hora(String texto) =>
        texto.length >= 5 ? texto.substring(0, 5) : texto;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(r.title),
        content: Text(
          [
            'Categoría: ${r.category}',
            if (r.address.isNotEmpty) 'Dirección: ${r.address}',
            if (r.scheduleStart.isNotEmpty)
              'Horario: ${hora(r.scheduleStart)} - ${hora(r.scheduleEnd)}',
            if (r.availableSpots != null)
              'Plazas disponibles: ${r.availableSpots}',
            if (r.isEmergency) 'Recurso de emergencia',
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Mapa',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            _cargando
                ? 'Buscando recursos...'
                : '${_recursos.length} recursos cerca de ti',
          ),
        ),
        actions: [
          // Menú para elegir el radio de búsqueda.
          PopupMenuButton<double>(
            tooltip: 'Radio de búsqueda',
            icon: const Icon(Icons.radar),
            onSelected: (radio) {
              _radioKm = radio;
              _cargar();
            },
            itemBuilder: (context) => [
              for (final radio in [1.0, 5.0, 10.0, 25.0, 0.0])
                PopupMenuItem(
                  value: radio,
                  child: Text(radio == 0 ? 'Todos' : '${radio.toInt()} km'),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: widget.cerrarSesion,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      // Botón para volver a buscar la ubicación y recargar.
      floatingActionButton: _seleccionado != null
          ? null
          : FloatingActionButton(
              onPressed: _cargando ? null : _cargar,
              backgroundColor: colorRecursos,
              foregroundColor: Colors.white,
              child: const Icon(Icons.my_location),
            ),
      // Stack: el mapa al fondo y encima los avisos y la tarjeta.
      body: _buscandoUbicacion
          // Mientras buscamos tu ubicación (unos segundos).
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: colorRecursos),
                  SizedBox(height: 12),
                  Text('Buscando tu ubicación...'),
                ],
              ),
            )
          : Stack(
              children: [
                FlutterMap(
                  mapController: _controladorMapa,
                  options: MapOptions(
                    // Centrado en ti; Madrid solo si no hay ubicación.
                    initialCenter:
                        _miPosicion ?? const LatLng(40.4168, -3.7038),
                    initialZoom: 14,
                    minZoom: 3,
                    maxZoom: 18,
                    onMapReady: () => _mapaListo = true,
                    // Pulsar en el mapa oculta la tarjeta.
                    onTap: (toque, punto) =>
                        setState(() => _seleccionado = null),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.redfugio_frontend2',
                    ),
                    MarkerLayer(
                      markers: [
                        for (final recurso in _recursos)
                          Marker(
                            point: LatLng(recurso.latitud!, recurso.longitud!),
                            width: 44,
                            height: 44,
                            alignment:
                                Alignment.topCenter, // la punta en el punto
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _seleccionado = recurso),
                              child: _pin(recurso.category),
                            ),
                          ),
                        // Punto azul del usuario.
                        if (_miPosicion != null)
                          Marker(
                            point: _miPosicion!,
                            width: 18,
                            height: 18,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E88E5),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (_cargando)
                  const LinearProgressIndicator(color: colorRecursos),
                // Botones de zoom (+ y −) a la derecha.
                Align(
                  alignment: Alignment.centerRight,
                  child: Card(
                    margin: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Acercar',
                          onPressed: () => _zoom(1),
                          icon: const Icon(Icons.add, color: colorRecursos),
                        ),
                        IconButton(
                          tooltip: 'Alejar',
                          onPressed: () => _zoom(-1),
                          icon: const Icon(Icons.remove, color: colorRecursos),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_hayError)
                  Card(
                    margin: const EdgeInsets.all(16),
                    child: ListTile(
                      title: const Text('No se pudieron cargar los recursos.'),
                      trailing: TextButton(
                        onPressed: _cargar,
                        child: const Text('Reintentar'),
                      ),
                    ),
                  ),
                // Aviso pequeño si no hay recursos (el mapa se sigue viendo).
                if (!_cargando && !_hayError && _recursos.isEmpty)
                  Card(
                    margin: const EdgeInsets.all(16),
                    child: ListTile(
                      leading: const Icon(
                        Icons.info_outline,
                        color: colorRecursos,
                      ),
                      title: Text(
                        _radioKm == 0
                            ? 'Todavía no hay recursos publicados.'
                            : 'No hay recursos a menos de ${_radioKm.toInt()} km.',
                      ),
                      subtitle: const Text(
                        'Prueba con un radio mayor (botón de arriba).',
                      ),
                    ),
                  ),
                // Aviso si no tenemos tu ubicación.
                if (!_cargando && _miPosicion == null)
                  const Align(
                    alignment: Alignment.bottomLeft,
                    child: Card(
                      margin: EdgeInsets.fromLTRB(16, 16, 88, 24),
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'No se pudo obtener tu ubicación. Activa el GPS y da permiso a la app.',
                        ),
                      ),
                    ),
                  ),
                if (_seleccionado != null)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: _tarjetaInferior(_seleccionado!),
                  ),
              ],
            ),
    );
  }

  // Marcador con forma de pin, con el color e icono de su categoría.
  Widget _pin(String categoria) {
    final estilo = estiloCategoria(categoria);
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Icon(Icons.location_on, size: 44, color: estilo.color),
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: CircleAvatar(
            radius: 10,
            backgroundColor: Colors.white,
            child: Icon(estilo.icono, size: 13, color: estilo.color),
          ),
        ),
      ],
    );
  }

  // Panel de abajo: la misma tarjeta del listado + botón "Ver detalle".
  Widget _tarjetaInferior(ResourceModel recurso) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TarjetaRecurso(recurso: recurso, filtradoPorHorario: false),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => verDetalle(recurso),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorRecursos,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ver detalle'),
            ),
          ),
        ],
      ),
    );
  }
}
