import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiConstants {
  // Canlı Render.com Bulut Sunucumuz
  static const String baseUrl = "https://munire-ecommerce-workspace.onrender.com";

  // Endpoint'ler
  static const String login = "/auth/login";
  static const String register = "/auth/register";
  static const String products = "/products/";
  static const String categories = "/categories/";
  static const String cart = "/cart/";
  static const String wishlist = "/wishlist/";
  static const String orders = "/orders/";
}
