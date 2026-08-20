import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';

class AuthService {
  final DioClient _dioClient = DioClient();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // Giriş Yap (Login)
  Future<bool> login(String email, String password) async {
    try {
      final formData = {
        'username': email,
        'password': password,
      };

      Response response = await _dioClient.dio.post(
        '${ApiConstants.baseUrl}/auth/login',
        data: formData,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );

      if (response.statusCode == 200) {
        var data = response.data;
        String accessToken = data['access_token'];
        String refreshToken = data['refresh_token'];

        await _secureStorage.write(key: 'jwt_token', value: accessToken);
        await _secureStorage.write(key: 'refresh_token', value: refreshToken);

        print("Giriş başarılı! Token alındı.");
        return true;
      }
      return false;
    } catch (e) {
      print("Giriş hatası detayı: $e");
      return false;
    }
  }

  // Kayıt Ol (Register) - DioClient ile güncellendi
  Future<bool> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirm,
  }) async {
    try {
      Response response = await _dioClient.dio.post(
        '${ApiConstants.baseUrl}/auth/register',
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'email': email,
          'password': password,
          'password_confirm': passwordConfirm,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print('Kayıt hatası: ${response.data}');
        return false;
      }
    } catch (e) {
      print('Bağlantı hatası: $e');
      return false;
    }
  }

  // Çıkış Yap (Logout)
  Future<void> logout() async {
    try {
      await _secureStorage.delete(key: 'jwt_token');
      await _secureStorage.delete(key: 'refresh_token');
    } catch (e) {
      print("Çıkış hatası: $e");
    }
  }

  // Token Kontrolü
  Future<bool> isLoggedIn() async {
    String? token = await _secureStorage.read(key: 'jwt_token');
    return token != null && token.isNotEmpty;
  }
}

class TokenService {
  final _secureStorage = const FlutterSecureStorage();

  // Kullanıcı giriş yapmış mı kontrol et
  Future<bool> isLoggedIn() async {
    String? token = await _secureStorage.read(key: 'jwt_token');
    return token != null && token.isNotEmpty;
  }

  // Çıkış yap (Token'ı sil)
  Future<void> logout() async {
    await _secureStorage.delete(key: 'jwt_token');
  }
}