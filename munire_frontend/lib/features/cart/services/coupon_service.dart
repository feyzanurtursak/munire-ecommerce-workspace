import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';

class CouponResult {
  final String code;
  final double discountAmount;
  final double finalTotal;
  final String detail;

  CouponResult({
    required this.code,
    required this.discountAmount,
    required this.finalTotal,
    required this.detail,
  });
}

class CouponService {
  final DioClient _dioClient = DioClient();

  Future<CouponResult> applyCoupon(String code) async {
    try {
      final response = await _dioClient.dio.post(
        '/coupons/apply',
        data: {'code': code},
      );
      final data = response.data;
      return CouponResult(
        code: data['coupon_code'],
        discountAmount: (data['discount_amount'] as num).toDouble(),
        finalTotal: (data['final_total'] as num).toDouble(),
        detail: data['detail'] ?? 'Kupon uygulandı',
      );
    } on DioException catch (e) {
      final detail = e.response?.data is Map
          ? e.response?.data['detail']
          : 'Kupon uygulanamadı';
      throw Exception(detail);
    }
  }
}