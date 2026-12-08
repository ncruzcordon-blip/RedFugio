import 'package:flutter/material.dart';
import 'package:redfugio_frontend2/features/authentication/models/resource_model.dart';
import 'package:redfugio_frontend2/features/authentication/services/api_service.dart';

class ResourceProvider extends ChangeNotifier{
  final _apiService= ApiService();

  List<ResourceModel> resources = [];
  bool isLoading = false;
  String? errorMessage;
  String? actionErrorMessage;

  Future<void> getResources(
    String token, {
    double? lat,
    double? lng,
    double? radiusKm,
    int? categoryId,
    bool? openNow,
  }) async {
    isLoading=true;
    errorMessage=null;
    notifyListeners();

    try{  
      resources = await _apiService.getResourceModels(
        token,
        latitud: lat,
        longitud: lng,
        radioKm: radiusKm,
        categoryId: categoryId,
        abierto: openNow,
      );
      isLoading=false;
      notifyListeners();
    }catch (e){
      errorMessage = e.toString();
      isLoading = false;
      notifyListeners();
    }

  }
}