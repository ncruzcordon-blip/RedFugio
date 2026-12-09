import 'package:dio/dio.dart';
import 'package:redfugio_frontend2/core/storage/cache_datos.dart';
import 'package:redfugio_frontend2/features/authentication/models/category_model.dart';
import 'package:redfugio_frontend2/features/authentication/models/resource_model.dart';
import 'package:redfugio_frontend2/features/authentication/models/user_model.dart';

class ApiService {
  ApiService({Dio? dio})
    : _dio = dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://redfugioapi.iaknowhow.es/public/api',
              headers: {'Accept': 'application/json'},
            ),
          );

  final Dio _dio;

  Future<List<ResourceModel>> getResources(
    String token, {
    ({double latitud, double longitud})? posicion,
    bool abiertoAhora = false,
    double? radioKm, // Radio de búsqueda (lo usa el mapa)
  }) async {
    final datos = await _getCatalogo('/resources', token, {
      if (posicion != null) 'lat': posicion.latitud,
      if (posicion != null) 'lng': posicion.longitud,
      if (posicion != null && radioKm != null) 'radius_km': radioKm,
      if (abiertoAhora) 'open_now': true,
    });
    return datos.map(ResourceModel.fromJson).toList();
  }

  Future<List<String>> getCategories(String token) async {
    final datos = await _getCatalogo('/categories', token);
    return datos
        .map((categoria) => (categoria['name'] as String).trim())
        .where((nombre) => nombre.isNotEmpty)
        .toSet()
        .toList();
  }

  //MODO OFFLINE
  final _cache = CacheDatos();

  // Si los últimos datos vienen de la caché (sin conexión), aquí está la
  // fecha en que se guardaron. Si vienen de internet, es null.
  DateTime? fechaDatosGuardados;

  //CONEXION API
  Future<List<Map<String, dynamic>>> _getCatalogo(
    String ruta,
    String token, [
    Map<String, dynamic>? parametros,
  ]) async {
    try {
      final respuesta = await _dio.get<Map<String, dynamic>>(
        ruta,
        queryParameters: parametros,
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final cuerpo = respuesta.data;
      final datos = cuerpo?['data'];
      if (cuerpo?['success'] != true || datos is! List) {
        throw const FormatException('Respuesta de catálogo no válida');
      }
      final lista = datos.cast<Map<String, dynamic>>();
      await _cache.guardar(ruta, lista); // Hay conexión: guardamos copia
      fechaDatosGuardados = null;
      return lista;
    } on DioException catch (e) {
      // Si el servidor respondió (p. ej. 401), no es falta de conexión.
      if (e.response != null) rethrow;
      // Sin conexión: usamos lo guardado, si hay algo.
      final guardado = await _cache.leer(ruta);
      if (guardado == null) rethrow;
      fechaDatosGuardados = guardado.fecha;
      return guardado.datos;
    }
  }

  //PETICIONES 

  //LOGIN
  Future login(String email, String password) async{
    try{
        final respuesta= await _dio.post(
      '/login',
      data: {
        'email' : email,
        'password' : password
      }
    );

    return respuesta.data;

    }on DioException catch(e){

      if(e.response !=null && e.response?.data != null){
        return e.response!.data;
      }
    }
    
    //no ha habido respuesta del servidor
    throw Exception('No se ha podido conectar con el servidor');
  }

  //REGISTRO
  Future register(String name, String email, String password, String role, String? nombreOrganizacion) async{
    
    try{
      final respuesta= await _dio.post(
      '/register',
      data: {
        'name': name,
        'email' : email,
        'password' : password,
        'c_password': password,
        'role': role,
        'organization_name' : (role=='p' && nombreOrganizacion != null && nombreOrganizacion.isNotEmpty) ?
        nombreOrganizacion : '',
      }
    );

    return respuesta.data;

    }on DioException catch(e){
      //la API ha respondido con un error
      if(e.response != null && e.response?.data != null){
        return e.response!.data;
      }
    }
    
    throw Exception('No se ha podido conectar con el servidor');
  }

  //OBTENER USUARIOS
  Future<List<UserModel>> getUsers(String token) async{
    try{
      final respuesta= await _dio.get(
      '/users',
      options: Options(
        headers: {
          'Authorization' : 'Bearer $token',
        },
      ),
    );

    if(respuesta.data['success'] == true){
      final List<dynamic> json = respuesta.data['data'];
      final List<UserModel> usuarios= json.map((p) => UserModel.fromJson(p)).toList();
      return usuarios;
    }else{
      throw Exception(respuesta.data['message'] ?? 'Error al obtener usuarios');
    }
    }on DioException catch (e){
      throw Exception('Error en GET /users: ${e.message}');
    }
  }

  //ACTIVAR USUARIO
  Future activateUser(String idUser, String token) async {
    try{
      final respuesta= await _dio.post(
        '/activate',
        data: {
          'id': idUser,
        },
        options: Options(
          headers: {
            'Authorization' : 'Bearer $token'
          },
        ),
      );

      return respuesta.data;

    }on DioException catch (e){
      if (e.response != null && e.response?.data != null) {
        return e.response?.data;
      }
        throw Exception('Error al activar el usuario: ${e.message}');
    }
  }

  //DESACTIVAR USUARIO
  Future deactivateUser(String idUser, String token) async{
     try{
      final respuesta= await _dio.post(
        '/deactivate',
        data: {
          'id': idUser,
        },
        options: Options(
          headers: {
            'Authorization' : 'Bearer $token'
          },
        ),
      );

    return respuesta.data;

    }on DioException catch (e){
      if (e.response != null && e.response?.data != null) {
        return e.response?.data;
      }
      throw Exception('Error al desactivar el usuario: ${e.message}');
    }
  }

  //BORRAR USUARIO
   Future deleteUser(String idUser, String token) async{
     try{
      final respuesta= await _dio.post(
        '/deleteUser',
        data: {
          'id': idUser,
        },
        options: Options(
          headers: {
            'Authorization' : 'Bearer $token'
          },
        ),
      );

      return respuesta.data;

    }on DioException catch (e){
      if (e.response != null && e.response?.data != null) {
        return e.response?.data;
      }
        throw Exception('Error al eliminar el usuario: ${e.message}');
    }
  }

 //ACTUALIZAR NOMBRE
  Future updateUser(String idUser, String newName, String token) async {
    try {
      final respuesta = await _dio.post(
        '/updateUser',
        data: {
          'id': idUser,
          'name': newName,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

    return respuesta.data;

    } on DioException catch (e) {
      if (e.response != null && e.response?.data != null) {
        return e.response?.data;
      }
      throw Exception('Error al actualizar usuario: ${e.message}');
    }
  }

  //GET RESOURCES (modelo completo) --> ENTREGA 2
  Future<List<ResourceModel>> getResourceModels(
    String token, {
    double? latitud,
    double? longitud,
    double? radioKm,
    int? categoryId,
    bool? abierto,
  }) async {
    try {
      final respuesta = await _dio.get(
        '/resources',
        queryParameters: {
          if (latitud != null) 'lat': latitud,
          if (longitud != null) 'lng': longitud,
          if (radioKm != null) 'radius_km': radioKm,
          if (categoryId != null) 'category_id': categoryId,
          if (abierto == true) 'open_now': true,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (respuesta.data['success'] == true) {
        final List<dynamic> json = respuesta.data['data'];
        final List<ResourceModel> recursos =
            json.map((p) => ResourceModel.fromJson(p)).toList();
        return recursos;
      } else {
        throw Exception(
            respuesta.data['message'] ?? 'Error al obtener recursos');
      }
    } on DioException catch (e) {
      throw Exception('Error en GET /resources: ${e.message}');
    }
  }

  //GET CATEGORIES (modelo completo) --> ENTREGA 2
  Future<List<CategoryModel>> getCategoryModels(String token) async {
    try {
      final respuesta = await _dio.get(
        '/categories',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (respuesta.data['success'] == true) {
        final List<dynamic> json = respuesta.data['data'];
        final List<CategoryModel> categorias =
            json.map((c) => CategoryModel.fromJson(c)).toList();
        return categorias;
      } else {
        throw Exception(
            respuesta.data['message'] ?? 'Error al obtener categorías');
      }
    } on DioException catch (e) {
      throw Exception('Error en GET /categories: ${e.message}');
    }
  }
}
