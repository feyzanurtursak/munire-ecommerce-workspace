import 'package:flutter/material.dart';
import '../service/auth_service.dart';
import '../../../core/theme/theme_provider.dart';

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

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _kvkkAccepted = false;
  bool _isLoading = false;

  void _handleRegister() async {
    final fName = _firstNameController.text.trim();
    final lName = _lastNameController.text.trim();
    final email = _emailController.text.trim();
    final pwd = _passwordController.text.trim();
    final pwdConfirm = _passwordConfirmController.text.trim();

    if (fName.isEmpty || lName.isEmpty || email.isEmpty || pwd.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen tüm alanları doldurun.")),
      );
      return;
    }

    // 🔒 GÜÇLÜ ŞİFRE KONTROLÜ
    if (pwd.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Şifreniz en az 8 karakter uzunluğunda olmalıdır!"), backgroundColor: Colors.redAccent),
      );
      return;
    }

    if (!RegExp(r'[A-Za-z]').hasMatch(pwd) || !RegExp(r'[0-9]').hasMatch(pwd)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Şifreniz en az bir harf ve bir rakam içermelidir!"), backgroundColor: Colors.redAccent),
      );
      return;
    }

    if (pwd != pwdConfirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Şifreler birbiriyle eşleşmiyor!"), backgroundColor: Colors.redAccent),
      );
      return;
    }

    if (!_kvkkAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kayıt olmak için KVKK ve Gizlilik Sözleşmesini onaylamalısınız.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    bool success = await _authService.register(
      firstName: fName,
      lastName: lName,
      email: email,
      password: pwd,
      passwordConfirm: pwdConfirm,
    );

    setState(() => _isLoading = false);

    if (success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kayıt başarılı! Giriş yapabilirsiniz. 🌿"), backgroundColor: Color(0xFF839577)),
      );
      Navigator.pop(context);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kayıt başarısız. Lütfen bilgilerinizi kontrol edin."), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.text(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.spa_outlined, size: 54, color: Color(0xFF839577)),
              const SizedBox(height: 12),
              Text(
                "Aramıza Katılın",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.text(context)),
              ),
              const SizedBox(height: 6),
              Text(
                "Münire Hatun Doğal Ürünler Dünyası",
                style: TextStyle(fontSize: 14, color: AppColors.subtext(context)),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _firstNameController,
                      decoration: InputDecoration(
                        labelText: "Ad",
                        filled: true,
                        fillColor: AppColors.chipBg(context),
                        prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF839577)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _lastNameController,
                      decoration: InputDecoration(
                        labelText: "Soyad",
                        filled: true,
                        fillColor: AppColors.chipBg(context),
                        prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF839577)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: "E-Posta",
                  filled: true,
                  fillColor: AppColors.chipBg(context),
                  prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF839577)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: "Şifre (En az 8 karakter, harf & rakam)",
                  helperText: "🔒 En az 8 karakter, 1 harf ve 1 rakam içermelidir",
                  filled: true,
                  fillColor: AppColors.chipBg(context),
                  prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF839577)),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _passwordConfirmController,
                obscureText: _obscureConfirmPassword,
                decoration: InputDecoration(
                  labelText: "Şifre Tekrar",
                  filled: true,
                  fillColor: AppColors.chipBg(context),
                  prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF839577)),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirmPassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                    onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Checkbox(
                    value: _kvkkAccepted,
                    activeColor: const Color(0xFF839577),
                    onChanged: (val) => setState(() => _kvkkAccepted = val ?? false),
                  ),
                  Expanded(
                    child: Text(
                      "KVKK Aydınlatma Metni'ni ve Gizlilik Sözleşmesi'ni okudum, kabul ediyorum.",
                      style: TextStyle(fontSize: 12, color: AppColors.subtext(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  onPressed: _isLoading ? null : _handleRegister,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Kayıt Ol", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
