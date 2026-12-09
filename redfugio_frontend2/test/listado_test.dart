import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redfugio_frontend2/Front-end/Usuario/listado.dart';
import 'package:redfugio_frontend2/features/authentication/services/api_service.dart';
import 'package:redfugio_frontend2/features/authentication/models/resource_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Almacenamiento falso y vacío para la caché del modo offline.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const geolocalizacion = MethodChannel('flutter.baseflow.com/geolocator');

  testWidgets('Ordena por distancia, agrupa y combina los filtros', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mensajero = tester.binding.defaultBinaryMessenger;
    mensajero.setMockMethodCallHandler(geolocalizacion, (llamada) async {
      return switch (llamada.method) {
        'isLocationServiceEnabled' => true,
        'checkPermission' => 2,
        'getCurrentPosition' => {'latitude': 40.41, 'longitude': -3.70},
        _ => throw MissingPluginException(llamada.method),
      };
    });
    addTearDown(
      () => mensajero.setMockMethodCallHandler(geolocalizacion, null),
    );

    final peticiones = <RequestOptions>[];
    final recursos = [
      _recurso('Albergue Puerta Abierta', 'Alojamiento', '0.35'),
      _recurso('Duchas Municipales Sur', 'Higiene', 0.48),
      _recurso('Comedor Social La Esperanza', 'Comida', 0.12),
      _recurso('Comedor de San Isidro', 'Comida', 0.22),
      _recurso('Centro de Salud Centro', 'Salud', 0.8),
      _recurso(
        'Orientación Laboral Cáritas',
        'Documentación y Orientación',
        1.1,
      ),
    ];
    final api = _apiDePrueba(peticiones, (peticion) {
      if (peticion.path == '/categories') {
        return [
          for (final nombre in [
            'Comida',
            'Alojamiento',
            'Higiene',
            'Salud',
            'Documentación y Orientación',
            'Carga de Móvil',
          ])
            {'name': nombre},
        ];
      }
      if (peticion.queryParameters['open_now'] == true) {
        return [recursos[0], recursos[3], recursos[4]];
      }
      return recursos;
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Listado(token: 'token-prueba', cerrarSesion: () {}, api: api),
      ),
    );
    await tester.pumpAndSettle();

    expect(peticiones.single.path, '/resources');
    expect(peticiones.single.headers['Authorization'], 'Bearer token-prueba');
    expect(peticiones.single.queryParameters, {'lat': 40.41, 'lng': -3.70});
    final albergue = find.text('Albergue Puerta Abierta');
    final comedor = find.text('Comedor Social La Esperanza');
    expect(
      tester.getTopLeft(comedor).dy,
      lessThan(tester.getTopLeft(albergue).dy),
    );
    expect(find.text('120 m'), findsOneWidget);

    await tester.tap(find.text('Categoría'));
    await tester.pumpAndSettle();
    expect(find.text('Alojamiento'), findsOneWidget);
    expect(find.text('Comida'), findsOneWidget);
    expect(
      tester.getTopLeft(albergue).dy,
      lessThan(tester.getTopLeft(comedor).dy),
    );

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(peticiones.last.path, '/categories');
    expect(peticiones.last.headers['Authorization'], 'Bearer token-prueba');
    await tester.tap(find.widgetWithText(FilterChip, 'Comida'));
    await tester.tap(find.widgetWithText(FilterChip, 'Alojamiento'));
    await tester.tap(find.byType(Switch));
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();

    expect(peticiones.last.queryParameters, {
      'lat': 40.41,
      'lng': -3.70,
      'open_now': true,
    });
    expect(albergue, findsOneWidget);
    expect(find.text('Comedor de San Isidro'), findsOneWidget);
    expect(comedor, findsNothing);
    expect(find.text('Centro de Salud Centro'), findsNothing);
    expect(find.text('Filtros (3)'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Comida'))
          .selected,
      isTrue,
    );
    await tester.tap(find.text('Limpiar'));
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();
    expect(peticiones.last.queryParameters, {'lat': 40.41, 'lng': -3.70});
    expect(comedor, findsOneWidget);
    expect(find.text('Higiene'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Carga el catálogo con el permiso de ubicación denegado', (
    tester,
  ) async {
    final mensajero = tester.binding.defaultBinaryMessenger;
    mensajero.setMockMethodCallHandler(geolocalizacion, (llamada) async {
      return switch (llamada.method) {
        'isLocationServiceEnabled' => true,
        'checkPermission' || 'requestPermission' => 0,
        _ => throw MissingPluginException(llamada.method),
      };
    });
    addTearDown(
      () => mensajero.setMockMethodCallHandler(geolocalizacion, null),
    );
    final peticiones = <RequestOptions>[];
    final api = _apiDePrueba(
      peticiones,
      (_) => [_recurso('Albergue', 'Alojamiento', null)],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Listado(token: 'token-prueba', cerrarSesion: () {}, api: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(peticiones.single.queryParameters, isEmpty);
    expect(find.text('Albergue'), findsOneWidget);
    expect(
      find.text('Activa la ubicación para ver las distancias.'),
      findsOneWidget,
    );
  });

  test(
    'El horario nocturno abarca la medianoche y excluye la hora de cierre',
    () {
      final recurso = ResourceModel.fromJson({
        'title': 'Albergue',
        'schedule_start': '20:00:00',
        'schedule_end': '08:00:00',
      });
      expect(recurso.isOpenAt(19 * 60 + 59), isFalse);
      expect(recurso.isOpenAt(20 * 60), isTrue);
      expect(recurso.isOpenAt(0), isTrue);
      expect(recurso.isOpenAt(8 * 60), isFalse);
    },
  );
}

ApiService _apiDePrueba(
  List<RequestOptions> peticiones,
  List<Map<String, dynamic>> Function(RequestOptions) responder,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://redfugio.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (peticion, handler) {
        peticiones.add(peticion);
        handler.resolve(
          Response(
            requestOptions: peticion,
            data: {'success': true, 'data': responder(peticion)},
          ),
        );
      },
    ),
  );
  return ApiService(dio: dio);
}

Map<String, dynamic> _recurso(String nombre, String categoria, Object? km) => {
  'title': nombre,
  'category': categoria,
  'address': 'C/ Mayor 14',
  'distance_km': km,
  'schedule_start': '00:00:00',
  'schedule_end': '24:00:00',
};
