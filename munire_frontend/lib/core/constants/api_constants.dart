import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiConstants {
  // Platforma göre otomatik IP seçimi:
  // Android Emülatör: http://10.0.2.2:8000
  // Windows / Web / iOS: http://127.0.0.1:8000
  static String get baseUrl {
    if (kIsWeb) {
      return "http://127.0.0.1:8000";
    }
    try {
      if (Platform.isAndroid) {
        return "http://10.0.2.2:8000";
      }
    } catch (_) {}
    return "http://127.0.0.1:8000";
  }

  // Endpoint'ler
  static const String login = "/auth/login";
  static const String register = "/auth/register";
  static const String products = "/products/";
  static const String categories = "/categories/";
  static const String cart = "/cart/";
  static const String wishlist = "/wishlist/";
  static const String orders = "/orders/";
}