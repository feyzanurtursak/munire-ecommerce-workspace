import 'package:flutter/material.dart';
import '../service/auth_service.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({Key? key}) : super(key: key);

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final AuthService _authService = AuthService();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _passwordConfirmController = TextEditingController();

  // Onay kutularının durumları
  bool _kvkkAccepted = false;
  bool _commercialAccepted = false;
  bool _isLoading = false;

  void _handleRegister() async {
    // Validasyonlar
    if (_firstNameController.text.isEmpty ||
        _lastNameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen tüm alanları doldurun.")),
      );
      return;
    }

    if (_passwordController.text != _passwordConfirmController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Şifreler birbiriyle eşleşmiyor!")),
      );
      return;
    }

    if (!_kvkkAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kayıt olmak için KVKK metnini onaylamalısınız.")),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // AuthService içerisindeki register metoduna yeni alanları gönderiyoruz
    bool success = await _authService.register(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      passwordConfirm: _passwordConfirmController.text.trim(),
    );

    setState(() {
      _isLoading = false;
    });

    if (success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kayıt başarılı! Giriş yapabilirsiniz.")),
      );
      Navigator.pop(context); // Giriş ekranına geri dön
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kayıt başarısız. Bilgilerinizi kontrol edin.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C402E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Aramıza Katılın",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C402E),
                ),
              ),
              const SizedBox(height: 24),

              // Ad
              TextField(
                controller: _firstNameController,
                decoration: _inputDecoration("Ad"),
              ),
              const SizedBox(height: 16),

              // Soyad
              TextField(
                controller: _lastNameController,
                decoration: _inputDecoration("Soyad"),
              ),
              const SizedBox(height: 16),

              // E-posta
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration("E-posta"),
              ),
              const SizedBox(height: 16),

              // Şifre
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: _inputDecoration("Şifre"),
              ),
              const SizedBox(height: 16),

              // Şifre Tekrar
              TextField(
                controller: _passwordConfirmController,
                obscureText: true,
                decoration: _inputDecoration("Şifre Tekrar"),
              ),
              const SizedBox(height: 16),

              // KVKK Onay Kutusu
              CheckboxListTile(
                title: const Text(
                  "Kişisel verilerimin korunması (KVKK) metnini okudum ve onaylıyorum.",
                  style: TextStyle(fontSize: 12, color: Color(0xFF4A5D4E)),
                ),
                value: _kvkkAccepted,
                activeColor: const Color(0xFF2C402E),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                onChanged: (value) {
                  setState(() {
                    _kvkkAccepted = value ?? false;
                  });
                },
              ),

              // Elektronik İleti Onay Kutusu
              CheckboxListTile(
                title: const Text(
                  "Kampanya ve yeniliklerden haberdar olmak için elektronik ticari ileti almayı kabul ediyorum.",
                  style: TextStyle(fontSize: 12, color: Color(0xFF4A5D4E)),
                ),
                value: _commercialAccepted,
                activeColor: const Color(0xFF2C402E),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                onChanged: (value) {
                  setState(() {
                    _commercialAccepted = value ?? false;
                  });
                },
              ),
              const SizedBox(height: 24),

              // Kayıt Ol Butonu
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C402E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    "Kayıt Ol",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}