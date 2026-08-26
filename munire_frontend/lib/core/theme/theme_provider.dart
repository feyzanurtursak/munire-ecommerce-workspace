import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeProvider extends ChangeNotifier {
  static final ThemeProvider _instance = ThemeProvider._internal();
  factory ThemeProvider() => _instance;
  ThemeProvider._internal() {
    _loadTheme();
  }

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> _loadTheme() async {
    final savedTheme = await _storage.read(key: 'app_theme');
    if (savedTheme == 'dark') {
      _themeMode = ThemeMode.dark;
      notifyListeners();
    }
  }

  Future<void> toggleTheme(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    await _storage.write(key: 'app_theme', value: isDark ? 'dark' : 'light');
    notifyListeners();
  }
}

// Tüm sayfalarda temaya göre otomatik renk veren dinamik renk sınıfı
class AppColors {
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color bg(BuildContext context) => isDark(context) ? const Color(0xFF141814) : const Color(0xFFF8F6F1);
  static Color card(BuildContext context) => isDark(context) ? const Color(0xFF202621) : Colors.white;
  static Color text(BuildContext context) => isDark(context) ? const Color(0xFFF2EFE9) : const Color(0xFF36312E);
  static Color subtext(BuildContext context) => isDark(context) ? const Color(0xFFA6A39D) : const Color(0xFF706B65);
  static Color chipBg(BuildContext context) => isDark(context) ? const Color(0xFF283029) : const Color(0xFFF4F1EA);
  static const Color primary = Color(0xFF839577);
}
