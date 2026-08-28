import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';

class CouponModel {
  final int id;
  final String code;
  final String discountType;
  final double discountValue;
  final int discountPercent;
  final double minOrderAmount;
  final bool isGlobal;
  final bool active;
  final String? validUntil;

  CouponModel({
    required this.id,
    required this.code,
    this.discountType = "percent",
    this.discountValue = 0.0,
    required this.discountPercent,
    this.minOrderAmount = 0.0,
    this.isGlobal = true,
    required this.active,
    this.validUntil,
  });

  factory CouponModel.fromJson(Map<String, dynamic> json) {
    return CouponModel(
      id: json['id'],
      code: json['code'] ?? '',
      discountType: json['discount_type'] ?? 'percent',
      discountValue: (json['discount_value'] ?? 0.0).toDouble(),
      discountPercent: json['discount_percent'] ?? 0,
      minOrderAmount: (json['min_order_amount'] ?? 0.0).toDouble(),
      isGlobal: json['is_global'] ?? true,
      active: json['active'] ?? true,
      validUntil: json['valid_until'],
    );
  }
}

class AdminCouponService {
  final DioClient _dioClient = DioClient();

  // Tüm kuponları listele
  Future<List<CouponModel>> getAllCoupons() async {
    try {
      final response = await _dioClient.dio.get('/coupons/');
      final List<dynamic> data = response.data;
      return data.map((json) => CouponModel.fromJson(json)).toList();
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Kuponlar yüklenemedi');
    }
  }

  // Yeni kupon oluştur (Tutar / Yüzde / Alt Limit)
  Future<bool> createCoupon({
    required String code,
    required String discountType,
    required double discountValue,
    double minOrderAmount = 0.0,
    String? validUntil,
  }) async {
    try {
      await _dioClient.dio.post('/coupons/', data: {
        'code': code,
        'discount_type': discountType,
        'discount_value': discountValue,
        'discount_percent': discountType == 'percent' ? discountValue.round() : 0,
        'min_order_amount': minOrderAmount,
        if (validUntil != null) 'valid_until': validUntil,
      });
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Kupon oluşturulamadı');
    }
  }

  // Kupon aktif/pasif yapma
  Future<bool> toggleCoupon(int couponId) async {
    try {
      await _dioClient.dio.put('/coupons/$couponId/toggle');
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'İşlem başarısız');
    }
  }

  // Kupon sil
  Future<bool> deleteCoupon(int couponId) async {
    try {
      await _dioClient.dio.delete('/coupons/$couponId');
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Kupon silinemedi');
    }
  }

  // Ürün fiyat güncelleme (Net TL)
  Future<bool> updateProductPrice(int productId, {double? price, double? oldPrice}) async {
    try {
      await _dioClient.dio.put('/products/$productId/price', data: {
        if (price != null) 'price': price,
        if (oldPrice != null) 'old_price': oldPrice,
      });
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Fiyat güncellenemedi');
    }
  }

  // Yeni Ürün Oluştur
  Future<bool> createProduct(Map<String, dynamic> data) async {
    try {
      await _dioClient.dio.post('/products/', data: data);
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Ürün eklenemedi');
    }
  }

  // Ürün güncelle (Kategori, Ad, Fiyat, Stok)
  Future<bool> updateProduct(int productId, Map<String, dynamic> data) async {
    try {
      await _dioClient.dio.put('/products/$productId', data: data);
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Ürün güncellenemedi');
    }
  }

  // Ürün sil
  Future<bool> deleteProduct(int productId) async {
    try {
      await _dioClient.dio.delete('/products/$productId');
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Ürün silinemedi');
    }
  }
}
