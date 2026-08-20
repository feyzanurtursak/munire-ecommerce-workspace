import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CartService {
  final DioClient _dioClient = DioClient();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // Sepete Ürün Ekleme
  Future<bool> addToCart(int productId, int quantity) async {
    try {
      Response response = await _dioClient.dio.post(
        '${ApiConstants.baseUrl}/cart/add',
        data: {
          'product_id': productId,
          'quantity': quantity,
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      if (e is DioException) {
        print("🔴 DİO HATASI: ${e.response?.statusCode}");
        print("🔴 HATA DETAYI: ${e.response?.data}");
      }
      return false;
    }
  }

  Future<void> updateCartItemQuantity(int itemId, int quantity) async {
    String? token = await _secureStorage.read(key: 'jwt_token');

    // PATCH yerine PUT kullanıyoruz ve endpoint yolunu FastAPI'ye (/cart/item/) uyarlıyoruz
    await _dioClient.dio.put(
      '${ApiConstants.baseUrl}/cart/item/$itemId',
      data: {'quantity': quantity},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  // --- YENİ EKLENEN: Sepeti Getir ---
  Future<Map<String, dynamic>> getCart() async {
    try {
      Response response = await _dioClient.dio.get('${ApiConstants.baseUrl}/cart/');
      return response.data;
    } catch (e) {
      print("Sepet getirme hatası: $e");
      throw Exception('Sepet yüklenemedi: $e');
    }
  }

  // --- YENİ EKLENEN: Sepetten Ürün Sil ---
  Future<bool> removeFromCart(int cartItemId) async {
    try {
      // Backend'deki silme endpoint rotana göre (örn: /cart/item/{id} veya /cart/{id})
      Response response = await _dioClient.dio.delete('${ApiConstants.baseUrl}/cart/item/$cartItemId');
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print("Ürün silme hatası: $e");
      return false;
    }
  }

  // Siparişi Tamamla (Checkout)
  Future<bool> checkout() async {
    try {
      Response response = await _dioClient.dio.post('${ApiConstants.baseUrl}/cart/checkout');
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print("Sipariş tamamlama hatası: $e");
      return false;
    }
  }
}