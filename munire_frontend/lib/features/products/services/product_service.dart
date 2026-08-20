import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../models/product_model.dart';

class ProductService {
  final DioClient _dioClient = DioClient();

  // Tüm ürünleri veya kategoriye göre ürünleri getiren temel metod
  Future<List<ProductModel>> getProducts({int? categoryId}) async {
    try {
      String url = '${ApiConstants.baseUrl}/products/';
      if (categoryId != null && categoryId != 0) {
        url += '?category_id=$categoryId';
      }

      Response response = await _dioClient.dio.get(url);

      List<dynamic> data = response.data;
      return data.map((json) => ProductModel.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Ürünler yüklenemedi: $e');
    }
  }
// Backend'deki /products/search endpoint'ine istek atan fonksiyon (Dio ile güncellendi)
  Future<List<ProductModel>> searchProducts(String query) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.baseUrl}/products/search',
        queryParameters: {'query': query},
      );

      if (response.statusCode == 200) {
        // Dio, gelen veriyi otomatik olarak JSON'a çevirdiği için doğrudan liste olarak alabiliriz
        List<dynamic> data = response.data;
        return data.map((json) => ProductModel.fromJson(json)).toList();
      } else {
        throw Exception("Arama başarısız oldu: ${response.statusCode}");
      }
    } catch (e) {
      print("Arama hatası: $e");
      return [];
    }
  }

  // Home view tarafındaki çağrıyı destekleyen metod
  Future<List<ProductModel>> getProductsByCategory(int categoryId) async {
    return getProducts(categoryId: categoryId);
  }

  // product_service.dart içine ekle
  Future<void> uploadProductImage(int productId, String imagePath) async {
    FormData formData = FormData.fromMap({
      "file": await MultipartFile.fromFile(imagePath, filename: "product_$productId.jpg"),
    });

    // Backend'deki upload-image endpoint'ine isteği atıyoruz
    await _dioClient.dio.post(
      '${ApiConstants.baseUrl}/products/$productId/upload-image',
      data: formData,
    );
  }
}