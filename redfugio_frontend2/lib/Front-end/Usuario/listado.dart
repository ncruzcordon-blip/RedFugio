import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:redfugio_frontend2/features/authentication/services/api_service.dart';
import 'package:redfugio_frontend2/features/authentication/models/resource_model.dart';

import 'categoria_recurso.dart';
import 'filtro_necesidad.dart';

enum _Orden { proximidad, categoria }

class Listado extends StatefulWidget {
  const Listado({
    super.key,
    required this.token,
    required this.cerrarSesion,
    this.api,
  });

  final String token;
  final VoidCallback cerrarSesion;
  final ApiService? api;

  @override
  State<Listado> createState() => _ListadoState();
}

class _ListadoState extends State<Listado> {
  late final ApiService _api = widget.api ?? ApiService();
  late Future<List<ResourceModel>> _recursos;
  List<String>? _categorias;
  Position? _posicion;
  bool _buscandoUbicacion = true;
  _Orden _orden = _Orden.proximidad;
  FiltroRecursos _filtro = (categorias: const {}, abiertoAhora: false);

  @override
  void initState() {
    super.initState();
    _recursos = _cargarConUbicacion();
  }

  Future<List<ResourceModel>> _cargarConUbicacion() async {
    Position? posicion;
    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        var permiso = await Geolocator.checkPermission();
        if (permiso == LocationPermission.denied) {
          permiso = await Geolocator.requestPermission();
        }
        if (permiso != LocationPermission.denied &&
            permiso != LocationPermission.deniedForever) {
          posicion = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 10),
            ),
          );
        }
      }
    } catch (_) {
      // Si falla la ubicación, el catálogo se puede consultar igualmente.
    }
    if (!mounted) return [];
    setState(() {
      _posicion = posicion ?? _posicion;
      _buscandoUbicacion = false;
    });
    return _cargarRecursos();
  }

  Future<List<ResourceModel>> _cargarRecursos() {
    final posicion = _posicion;
    return _api.getResources(
      widget.token,
      posicion: posicion == null
          ? null
          : (latitud: posicion.latitude, longitud: posicion.longitude),
      abiertoAhora: _filtro.abiertoAhora,
    );
  }

  Future<void> _recargar() async {
    setState(() => _recursos = _cargarRecursos());
    try {
      await _recursos;
    } catch (_) {
      // FutureBuilder muestra el error y ofrece reintentar.
    }
  }

  Future<List<String>> _cargarCategorias() async {
    return _categorias ??= await _api.getCategories(widget.token);
  }

  Future<void> _abrirFiltros() async {
    final filtro = await showModalBottomSheet<FiltroRecursos>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) => SafeArea(
        top: false,
        child: FiltroNecesidad(
          inicial: _filtro,
          cargarCategorias: _cargarCategorias,
        ),
      ),
    );
    if (!mounted || filtro == null) return;
    setState(() {
      final cambiarHorario = filtro.abiertoAhora != _filtro.abiertoAhora;
      _filtro = filtro;
      if (cambiarHorario) _recursos = _cargarRecursos();
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtrosActivos =
        _filtro.categorias.length + (_filtro.abiertoAhora ? 1 : 0);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172033),
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE1E6EB))),
        title: const Text(
          'Recursos cerca de ti',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar ubicación',
            onPressed: _buscandoUbicacion
                ? null
                : () => setState(() {
                    _buscandoUbicacion = true;
                    _recursos = _cargarConUbicacion();
                  }),
            icon: const Icon(Icons.my_location),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: widget.cerrarSesion,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: _buscandoUbicacion
          ? null
          : FloatingActionButton.extended(
              onPressed: _abrirFiltros,
              elevation: 2,
              backgroundColor: colorRecursos,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.tune),
              label: Text(
                filtrosActivos == 0 ? 'Filtros' : 'Filtros ($filtrosActivos)',
              ),
              tooltip: 'Filtrar por necesidad',
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<_Orden>(
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (estados) => estados.contains(WidgetState.selected)
                              ? colorRecursos
                              : const Color(0xFF475569),
                        ),
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (estados) => estados.contains(WidgetState.selected)
                              ? Colors.white
                              : const Color(0xFFF4F6F8),
                        ),
                        side: const WidgetStatePropertyAll(
                          BorderSide(color: Color(0xFFDCE3E9)),
                        ),
                        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
                        visualDensity: VisualDensity.standard,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 6),
                        ),
                      ),
                      segments: const [
                        ButtonSegment(
                          value: _Orden.proximidad,
                          label: Text(
                            'Proximidad',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        ButtonSegment(
                          value: _Orden.categoria,
                          label: Text('Categoría', textAlign: TextAlign.center),
                        ),
                      ],
                      selected: {_orden},
                      onSelectionChanged: (orden) =>
                          setState(() => _orden = orden.single),
                    ),
                  ),
                ),
                if (!_buscandoUbicacion && _posicion == null)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 8, 18, 4),
                    child: Text(
                      'Activa la ubicación para ver las distancias.',
                      style: TextStyle(color: Color(0xFF475569)),
                    ),
                  ),
                Expanded(
                  child: FutureBuilder<List<ResourceModel>>(
                    future: _recursos,
                    builder: _construirResultados,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _construirResultados(
    BuildContext context,
    AsyncSnapshot<List<ResourceModel>> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: colorRecursos),
      );
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      final sinSesion =
          error is DioException && error.response?.statusCode == 401;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                sinSesion
                    ? 'La sesión ha caducado. Vuelve a iniciar sesión.'
                    : 'No se pudieron cargar los recursos.',
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: sinSesion ? widget.cerrarSesion : _recargar,
                child: Text(sinSesion ? 'Cerrar sesión' : 'Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    final visibles =
        snapshot.requireData.where((recurso) {
          return _filtro.categorias.isEmpty ||
              _filtro.categorias.contains(claveCategoria(recurso.category));
        }).toList()..sort((a, b) {
          final porDistancia = (a.distanceKm ?? double.infinity).compareTo(
            b.distanceKm ?? double.infinity,
          );
          return porDistancia != 0
              ? porDistancia
              : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });

    final grupos = <String, List<ResourceModel>>{};
    if (_orden == _Orden.categoria) {
      for (final recurso in visibles) {
        grupos.putIfAbsent(recurso.category, () => []).add(recurso);
      }
    }
    final encabezados = grupos.keys.toList()
      ..sort((a, b) => claveCategoria(a).compareTo(claveCategoria(b)));

    Widget tarjetas(List<ResourceModel> recursos) => SliverList.builder(
      itemCount: recursos.length,
      itemBuilder: (context, index) => TarjetaRecurso(
        recurso: recursos[index],
        filtradoPorHorario: _filtro.abiertoAhora,
        enCache: _api.fechaDatosGuardados != null,
      ),
    );

    return RefreshIndicator(
      color: colorRecursos,
      onRefresh: _recargar,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            sliver: SliverMainAxisGroup(
              slivers: [
                // Aviso amarillo si estamos sin conexión (modo offline).
                if (_api.fechaDatosGuardados != null)
                  SliverToBoxAdapter(
                    child: AvisoSinConexion(fecha: _api.fechaDatosGuardados!),
                  ),
                if (visibles.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Text(
                        _filtro.categorias.isEmpty && !_filtro.abiertoAhora
                            ? 'No hay recursos disponibles.'
                            : 'No hay recursos que coincidan con los filtros.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else if (grupos.isEmpty)
                  tarjetas(visibles)
                else
                  for (final categoria in encabezados) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                        child: Text(
                          categoria,
                          style: const TextStyle(
                            color: Color(0xFF172033),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    tarjetas(grupos[categoria]!),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Tarjeta de un recurso. Es pública porque también la usa el mapa.
class TarjetaRecurso extends StatelessWidget {
  const TarjetaRecurso({
    super.key,
    required this.recurso,
    required this.filtradoPorHorario,
    this.enCache = false,
  });

  final ResourceModel recurso;
  final bool filtradoPorHorario;
  final bool enCache; // true = datos guardados, sin conexión

  @override
  Widget build(BuildContext context) {
    final estilo = estiloCategoria(recurso.category);
    final distancia = recurso.distanceKm;
    final ahora = TimeOfDay.now();
    final minutos = ahora.hour * 60 + ahora.minute;
    final horario = _etiquetaHorario(minutos);

    return Semantics(
      container: true,
      label: recurso.category,
      child: Card(
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 10),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE0E6EC)),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: estilo.color, width: 5)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 12, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: estilo.color.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(
                        estilo.icono,
                        color: Color.alphaBlend(
                          Colors.black.withValues(alpha: 0.28),
                          estilo.color,
                        ),
                        size: 23,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recurso.title,
                        style: const TextStyle(
                          color: Color(0xFF172033),
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      if (recurso.address.isNotEmpty)
                        Text(
                          recurso.address,
                          style: const TextStyle(color: Color(0xFF475569)),
                        ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (distancia != null)
                            _Etiqueta(
                              texto: distancia < 1
                                  ? '${(distancia * 1000).round()} m'
                                  : '${distancia.toStringAsFixed(1).replaceAll('.', ',')} km',
                              fondo: const Color(0xFFE0F3F1),
                              tinta: const Color(0xFF105A55),
                            ),
                          horario,
                          if (enCache)
                            const _Etiqueta(
                              texto: 'En caché',
                              fondo: Color(0xFFEDF1F5),
                              tinta: Color(0xFF475569),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _etiquetaHorario(int minutos) {
    final abierto = recurso.isOpenAt(minutos);
    final fin = recurso.endMinutes;
    if (abierto == true && fin != null && (fin - minutos) % 1440 <= 60) {
      return _Etiqueta(
        texto: 'Cierra ${_formatearHora(fin)}',
        fondo: const Color(0xFFFFF1C9),
        tinta: const Color(0xFF7F5000),
      );
    }
    if (abierto == true || filtradoPorHorario) {
      return const _Etiqueta(
        texto: 'Abierto',
        fondo: Color(0xFFDCF8E6),
        tinta: Color(0xFF166534),
      );
    }
    return _Etiqueta(
      texto: abierto == false && recurso.startMinutes != null
          ? 'Cerrado · Abre ${_formatearHora(recurso.startMinutes!)}'
          : 'Horario sin indicar',
      fondo: const Color(0xFFEDF1F5),
      tinta: const Color(0xFF475569),
    );
  }

  String _formatearHora(int minutos) {
    final hora = (minutos ~/ 60).toString().padLeft(2, '0');
    final minuto = (minutos % 60).toString().padLeft(2, '0');
    return '$hora:$minuto';
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({
    required this.texto,
    required this.fondo,
    required this.tinta,
  });

  final String texto;
  final Color fondo;
  final Color tinta;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(color: fondo, shape: const StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          texto,
          style: TextStyle(
            color: tinta,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// Aviso amarillo del modo offline: "Sin conexión — mostrando datos
// guardados el 18/11 10:32". Lo usan el listado y el mapa.
class AvisoSinConexion extends StatelessWidget {
  const AvisoSinConexion({super.key, required this.fecha});

  final DateTime fecha;

  @override
  Widget build(BuildContext context) {
    String dos(int n) => n.toString().padLeft(2, '0');
    final texto = '${dos(fecha.day)}/${dos(fecha.month)} '
        '${dos(fecha.hour)}:${dos(fecha.minute)}';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1C9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, color: Color(0xFF7F5000), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sin conexión — mostrando datos guardados el $texto',
              style: const TextStyle(
                color: Color(0xFF7F5000),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
