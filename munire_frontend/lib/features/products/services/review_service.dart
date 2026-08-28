import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';

class ReviewModel {
  final int id;
  final int userId;
  final int productId;
  final int rating;
  final String? comment;
  final String userName;

  ReviewModel({
    required this.id,
    required this.userId,
    required this.productId,
    required this.rating,
    this.comment,
    this.userName = 'Doğrulanmış Müşteri 🌿',
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      productId: json['product_id'] ?? 0,
      rating: json['rating'] ?? 5,
      comment: json['comment'],
      userName: json['user_name'] ?? (json['user'] != null && json['user']['name'] != null ? json['user']['name'] : 'Doğrulanmış Müşteri 🌿'),
    );
  }
}

// Kullanıcının yorum yapma yetkisi bilgisi
class ReviewPermission {
  final bool canReview;
  final bool hasPurchased;
  final bool alreadyReviewed;

  ReviewPermission({
    required this.canReview,
    required this.hasPurchased,
    required this.alreadyReviewed,
  });

  factory ReviewPermission.fromJson(Map<String, dynamic> json) {
    return ReviewPermission(
      canReview: json['can_review'] ?? false,
      hasPurchased: json['has_purchased'] ?? false,
      alreadyReviewed: json['already_reviewed'] ?? false,
    );
  }
}

class ReviewService {
  final DioClient _dioClient = DioClient();

  // 1. Ürüne ait yorumları getir
  Future<List<ReviewModel>> getProductReviews(int productId) async {
    try {
      final response = await _dioClient.dio.get('/reviews/product/$productId');
      final List<dynamic> data = response.data;
      return data.map((json) => ReviewModel.fromJson(json)).toList();
    } on DioException catch (_) {
      return [];
    }
  }

  // 2. Kullanıcı bu ürüne yorum yapabilir mi kontrol et
  Future<ReviewPermission> canUserReview(int productId) async {
    try {
      final response = await _dioClient.dio.get('/reviews/product/$productId/can-review');
      return ReviewPermission.fromJson(response.data);
    } on DioException catch (_) {
      return ReviewPermission(canReview: false, hasPurchased: false, alreadyReviewed: false);
    }
  }

  // 3. Ürüne yeni yorum ekle
  Future<bool> addReview(int productId, int rating, String comment) async {
    try {
      final response = await _dioClient.dio.post(
        '/reviews/product/$productId',
        data: {
          'rating': rating,
          'comment': comment,
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } on DioException catch (e) {
      final detail = e.response?.data is Map ? e.response?.data['detail'] : e.message;
      throw Exception(detail ?? 'Yorum gönderilemedi');
    }
  }
}
