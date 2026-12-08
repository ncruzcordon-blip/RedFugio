import 'package:flutter/material.dart';
import 'package:redfugio_frontend2/features/authentication/models/category_model.dart';
import 'package:redfugio_frontend2/features/authentication/services/api_service.dart';

class CategoryProvider extends ChangeNotifier{
  
  final _apiService= ApiService();
  
  List<CategoryModel> categories = [];
  bool isLoading = false;
  String? errorMessage;
  String? actionErrorMessage;

  Future<void> getCategories(String token) async{
    isLoading=true;
    errorMessage=null;
    notifyListeners();

    try{
      categories= await _apiService.getCategoryModels(token);
      isLoading=false;
      notifyListeners();
    }catch (e){
      errorMessage = e.toString();
      isLoading = false;
      notifyListeners();
    }

  }

}