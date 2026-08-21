import 'package:dio/dio.dart';
import 'package:munire_frontend/core/constants/api_constants.dart';
import 'package:munire_frontend/core/network/dio_client.dart';
import '../../orders/models/order_model.dart';

class AdminOrderService {
  final DioClient _dioClient = DioClient();

  // Tüm siparişleri getir (Admin Yetkili)
  Future<List<Order>> getAllOrders() async {
    try {
      final response = await _dioClient.dio.get('/admin/orders');
      final List<dynamic> data = response.data;
      final orders = data.map((json) => Order.fromJson(json)).toList();
      return orders;
    } on DioException catch (e) {
      final detail = e.response?.data is Map
          ? (e.response?.data['detail'] ?? 'Siparişler yüklenemedi')
          : 'Siparişler yüklenemedi';
      throw Exception(detail);
    }
  }

  // Sipariş Durumunu Güncelle (Admin Yetkili)
  Future<Order> updateOrderStatus(
    int orderId,
    String newStatus, {
    String? trackingNumber,
    String? shippingCompany,
  }) async {
    try {
      final response = await _dioClient.dio.put(
        '/admin/orders/$orderId/status',
        data: {
          'status': newStatus,
          if (trackingNumber != null && trackingNumber.isNotEmpty)
            'tracking_number': trackingNumber,
          if (shippingCompany != null && shippingCompany.isNotEmpty)
            'shipping_company': shippingCompany,
        },
      );
      return Order.fromJson(response.data);
    } on DioException catch (e) {
      final detail = e.response?.data is Map
          ? (e.response?.data['detail'] ?? 'Sipariş durumu güncellenemedi')
          : 'Sipariş durumu güncellenemedi';
      throw Exception(detail);
    }
  }
}
