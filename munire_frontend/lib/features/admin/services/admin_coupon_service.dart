import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';

class CouponModel {
  final int id;
  final String code;
  final int discountPercent;
  final bool active;
  final String? validUntil;

  CouponModel({
    required this.id,
    required this.code,
    required this.discountPercent,
    required this.active,
    this.validUntil,
  });

  factory CouponModel.fromJson(Map<String, dynamic> json) {
    return CouponModel(
      id: json['id'],
      code: json['code'] ?? '',
      discountPercent: json['discount_percent'] ?? 0,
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

  // Yeni kupon oluştur
  Future<bool> createCoupon(String code, int discountPercent, {String? validUntil}) async {
    try {
      await _dioClient.dio.post('/coupons/', data: {
        'code': code,
        'discount_percent': discountPercent,
        if (validUntil != null) 'valid_until': validUntil,
      });
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Kupon oluşturulamadı');
    }
  }

  // Kupon aktif/pasif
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

  // Ürün fiyat güncelle (indirim uygula)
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
  // Ürün güncelle (ad, açıklama, stok, fiyat, kategori)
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

  // Yeni ürün oluştur
  Future<bool> createProduct(Map<String, dynamic> data) async {
    try {
      await _dioClient.dio.post('/products/', data: data);
      return true;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Ürün oluşturulamadı');
    }
  }
}