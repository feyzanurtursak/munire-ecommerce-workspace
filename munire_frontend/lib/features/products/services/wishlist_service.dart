import 'package:dio/dio.dart';
import 'package:munire_frontend/core/constants/api_constants.dart';
import 'package:munire_frontend/core/network/dio_client.dart';
import '../models/product_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class WishlistService {
  final DioClient _dioClient = DioClient();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(); // Ekle

  // Favori Ürünleri Listele
  Future<List<ProductModel>> getWishlist() async {
    try {
      // Güvenli depodan token'ı okuyoruz (Anahtarımız 'jwt_token')
      String? token = await _secureStorage.read(key: 'jwt_token');

      Response response = await _dioClient.dio.get(
        '${ApiConstants.baseUrl}/wishlist/',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token', // Token'ı buraya veriyoruz
          },
        ),
      );

      List<dynamic> data = response.data;
      return data.map((json) => ProductModel.fromJson(json['product'])).toList();
    } catch (e) {
      print("Favoriler yüklenemedi: $e");
      return [];
    }
  }

  // toggleWishlist fonksiyonun da aynı şekilde headers içine token almalı:
  Future<bool> toggleWishlist(int productId) async {
    try {
      String? token = await _secureStorage.read(key: 'jwt_token');

      Response response = await _dioClient.dio.post(
        '${ApiConstants.baseUrl}/wishlist/',
        data: {'product_id': productId},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      try {
        String? token = await _secureStorage.read(key: 'jwt_token');
        Response deleteResponse = await _dioClient.dio.delete(
          '${ApiConstants.baseUrl}/wishlist/$productId',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        return deleteResponse.statusCode == 200 || deleteResponse.statusCode == 204;
      } catch (deleteError) {
        print("Favori işlem hatası: $deleteError");
        return false;
      }
    }
  }
}