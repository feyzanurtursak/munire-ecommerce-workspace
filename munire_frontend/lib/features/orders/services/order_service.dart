import 'package:dio/dio.dart';
import 'package:munire_frontend/core/constants/api_constants.dart';
import 'package:munire_frontend/core/network/dio_client.dart';
import '../models/order_model.dart';

class OrderService {
  // Diğer servislerle (cart_service.dart) tutarlı olması için artık
  // ham Dio() yerine token interceptor'ı zaten kurulu olan DioClient
  // kullanılıyor. Böylece Authorization header'ını burada elle
  // eklemeye gerek kalmıyor.
  final DioClient _dioClient = DioClient();

  Future<Order> createOrder(String shippingAddress) async {
    try {
      final Response response = await _dioClient.dio.post(
        '/orders/',
        data: {'shipping_address': shippingAddress},
      );
      return Order.fromJson(response.data);
    } on DioException catch (e) {
      // Backend'den gelen detail mesajını (örn. "Sepetiniz boş!",
      // "Yetersiz stok!") kullanıcıya olduğu gibi gösterebilmek için
      // ayrıştırıyoruz.
      final detail = e.response?.data is Map
          ? (e.response?.data['detail'] ?? 'Sipariş oluşturulamadı')
          : 'Sipariş oluşturulamadı';
      throw Exception(detail);
    }
  }

  Future<List<Order>> getUserOrders() async {
    try {
      final Response response =
      await _dioClient.dio.get('/orders/');
      final List<dynamic> data = response.data;
      final orders = data.map((json) => Order.fromJson(json)).toList();
      // En yeni sipariş en üstte görünsün
      orders.sort((a, b) => b.id.compareTo(a.id));
      return orders;
    } on DioException catch (e) {
      throw Exception('Siparişler yüklenemedi: ${e.message}');
    }
  }

  Future<Order> getOrderDetail(int orderId) async {
    try {
      final Response response =
      await _dioClient.dio.get('/orders/$orderId');
      return Order.fromJson(response.data);
    } on DioException catch (e) {
      final detail = e.response?.data is Map
          ? (e.response?.data['detail'] ?? 'Sipariş bulunamadı')
          : 'Sipariş bulunamadı';
      throw Exception(detail);
    }
  }
  // İade Talebini Backend Veritabanına İlet
  Future<Order> requestReturn(int orderId, String reason, String returnCode) async {
    try {
      final Response response = await _dioClient.dio.put(
        '/orders/$orderId/return',
        data: {
          'status': 'iade_talebi',
          'tracking_number': returnCode,
          'shipping_company': 'İade Nedeni: $reason',
        },
      );
      return Order.fromJson(response.data);
    } on DioException catch (e) {
      final detail = e.response?.data is Map
          ? (e.response?.data['detail'] ?? 'İade talebi iletilemedi')
          : 'İade talebi iletilemedi';
      throw Exception(detail);
    }
  }
}