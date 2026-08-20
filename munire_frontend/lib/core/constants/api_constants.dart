class ApiConstants {
  // Android Emülatör kullanıyorsanız:
  static const String baseUrl = "http://10.0.2.2:8000";

  // Endpoint'ler
  static const String login = "/auth/login";
  static const String register = "/auth/register";
  static const String products = "$baseUrl/products/";
  static const String categories = "/categories/";
  static const String cart = "$baseUrl/cart/";
  static const String wishlist = "/wishlist/";
  static const String orders = "/orders/";
}