import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/api_constants.dart';

class DioClient {
  late final Dio dio;
  final FlutterSecureStorage constStorage = const FlutterSecureStorage();

  DioClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Interceptor: İstek atılmadan önce JWT Token'ı header'a ekler
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // /auth/login ve /auth/refresh isteklerine eski token'ı eklemeye
          // gerek yok (henüz token yok ya da zaten token yenileniyor).
          final isAuthEndpoint = options.path.contains('/auth/login') ||
              options.path.contains('/auth/refresh') ||
              options.path.contains('/auth/register');
          if (!isAuthEndpoint) {
            String? token = await constStorage.read(key: 'jwt_token');
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          final isUnauthorized = e.response?.statusCode == 401;
          final alreadyRetried = e.requestOptions.extra['retried'] == true;
          final isAuthEndpoint = e.requestOptions.path.contains('/auth/');

          // access_token süresi dolduğunda (backend "Kimlik bilgileri
          // doğrulanamadı" 401 döndüğünde) kullanıcıyı hemen login ekranına
          // atmak yerine, saklanan refresh_token ile sessizce yeni bir
          // access_token almayı ve orijinal isteği otomatik tekrar denemeyi
          // dene. Böylece kullanıcı 15-30 dakikada bir "oturumun düştü"
          // hatasıyla karşılaşmaz.
          if (isUnauthorized && !alreadyRetried && !isAuthEndpoint) {
            try {
              final refreshToken = await constStorage.read(key: 'refresh_token');
              if (refreshToken != null) {
                final refreshDio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
                final refreshResponse = await refreshDio.post(
                  '/auth/refresh',
                  data: {'refresh_token': refreshToken},
                );

                final newAccessToken = refreshResponse.data['access_token'] as String;
                await constStorage.write(key: 'jwt_token', value: newAccessToken);

                // Orijinal isteği yeni token ile tekrar dene
                final retryOptions = e.requestOptions;
                retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';
                retryOptions.extra = {...retryOptions.extra, 'retried': true};

                final retryResponse = await dio.fetch(retryOptions);
                return handler.resolve(retryResponse);
              }
            } catch (_) {
              // refresh_token de geçersizse oturum tamamen bitmiştir.
              // Token'ları temizleyelim ki uygulama tutarlı bir "çıkış
              // yapılmış" duruma dönsün (kullanıcı tekrar giriş yapmalı).
              await constStorage.delete(key: 'jwt_token');
              await constStorage.delete(key: 'refresh_token');
            }
          }

          return handler.next(e);
        },
      ),
    );
  }

  // DOĞRU YER: get metodu constructor'ın DIŞINDA, sınıfın doğrudan bir metodudur.
  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await dio.get(path, queryParameters: queryParameters);
      return response;
    } catch (e) {
      rethrow;
    }
  }
}