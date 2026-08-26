import 'package:flutter/material.dart';

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        title: const Text(
          "Gizlilik Politikası & KVKK",
          style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.security, color: Color(0xFF839577), size: 24),
                  SizedBox(width: 10),
                  Text(
                    "Münire Hatun Güvencesi",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontFamily: 'Serif'),
                  ),
                ],
              ),
              Divider(height: 30),
              Text(
                "1. Toplanan Veriler",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E)),
              ),
              SizedBox(height: 6),
              Text(
                "Münire Hatun olarak siparişlerinizin teslimatı ve hesap güvenliğiniz için yalnızca Ad-Soyad, E-posta adresi, Telefon numarası ve Teslimat Adresi bilgilerinizi işlemekteyiz. Kredi kartı bilgileriniz sunucularımızda asla saklanmamaktadır.",
                style: TextStyle(fontSize: 13, color: Color(0xFF706B65), height: 1.5),
              ),
              SizedBox(height: 16),
              Text(
                "2. Verilerin Kullanım Amacı",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E)),
              ),
              SizedBox(height: 6),
              Text(
                "Toplanan kişisel verileriniz yalnızca sipariş takibi, kargo gönderimi, faturanızın iletilmesi ve size özel tanımlanan indirim kuponlarının hesabınıza tanımlanması amacıyla kullanılır. Verileriniz üçüncü şahıslarla reklam veya pazarlama amacıyla paylaşılmaz.",
                style: TextStyle(fontSize: 13, color: Color(0xFF706B65), height: 1.5),
              ),
              SizedBox(height: 16),
              Text(
                "3. Veri Güvenliği ve Hesap Silme",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E)),
              ),
              SizedBox(height: 6),
              Text(
                "Kullanıcılarımız diledikleri zaman 'Hesap Ayarları' menüsü altından 'Hesabımı ve Tüm Verilerimi Sil' seçeneğini kullanarak tüm verilerini ve sipariş geçmişlerini kalıcı olarak sistemimizden silebilirler.",
                style: TextStyle(fontSize: 13, color: Color(0xFF706B65), height: 1.5),
              ),
              SizedBox(height: 16),
              Text(
                "4. İletişim",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E)),
              ),
              SizedBox(height: 6),
              Text(
                "Gizlilik politikamız veya kişisel verilerinizle ilgili her türlü soru için destek@munirehatun.com üzerinden bizimle iletişime geçebilirsiniz.",
                style: TextStyle(fontSize: 13, color: Color(0xFF706B65), height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
