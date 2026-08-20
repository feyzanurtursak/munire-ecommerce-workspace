import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:munire_frontend/core/constants/api_constants.dart';
import '../models/order_model.dart';

class OrderService {
  final Dio _dio = Dio();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<Order> createOrder(String shippingAddress) async {
    try {
      String? token = await _storage.read(key: 'jwt_token');

      Response response = await _dio.post(
        '${ApiConstants.baseUrl}/orders/',
        data: {
          'shipping_address': shippingAddress,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      return Order.fromJson(response.data);
    } catch (e) {
      throw Exception('Sipariş oluşturulamadı: $e');
    }
  }

  Future<List<Order>> getUserOrders() async {
    try {
      String? token = await _storage.read(key: 'jwt_token');

      Response response = await _dio.get(
        '${ApiConstants.baseUrl}/orders/',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      List<dynamic> data = response.data;
      return data.map((json) => Order.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Siparişler yüklenemedi: $e');
    }
  }
}