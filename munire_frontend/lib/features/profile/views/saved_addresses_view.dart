import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/dio_client.dart';

class SavedAddressesView extends StatefulWidget {
  const SavedAddressesView({Key? key}) : super(key: key);

  @override
  State<SavedAddressesView> createState() => _SavedAddressesViewState();
}

class _SavedAddressesViewState extends State<SavedAddressesView> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  List<Map<String, String>> _addresses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  String _userEmail = "";

  Future<void> _loadAddresses() async {
    try {
      final dioClient = DioClient();
      final profileRes = await dioClient.get('/profile/me');
      if (profileRes.statusCode == 200 && profileRes.data != null) {
        _userEmail = profileRes.data['email'] ?? "";
      }

      String storageKey = _userEmail.isNotEmpty ? 'saved_addresses_$_userEmail' : 'user_saved_addresses';
      String? addrJson = await _storage.read(key: storageKey);

      if (addrJson != null) {
        List<dynamic> list = jsonDecode(addrJson);
        setState(() {
          _addresses = list.map((e) => Map<String, String>.from(e)).toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAddressesToStorage() async {
    String storageKey = _userEmail.isNotEmpty ? 'saved_addresses_$_userEmail' : 'user_saved_addresses';
    await _storage.write(
      key: storageKey,
      value: jsonEncode(_addresses),
    );
  }


  void _showAddAddressDialog() {
    final titleController = TextEditingController(text: "Evim");
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final cityController = TextEditingController();
    final districtController = TextEditingController();
    final addressController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.add_location_alt, color: Color(0xFF839577)),
                  SizedBox(width: 8),
                  Text(
                    "Yeni Teslimat Adresi Ekle",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF36312E),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: "Adres Başlığı (Örn: Evim, İş)",
                  filled: true,
                  fillColor: const Color(0xFFF8F6F1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: "Alıcı Adı Soyadı",
                  filled: true,
                  fillColor: const Color(0xFFF8F6F1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: "Telefon Numarası",
                  filled: true,
                  fillColor: const Color(0xFFF8F6F1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cityController,
                      decoration: InputDecoration(
                        labelText: "İl",
                        filled: true,
                        fillColor: const Color(0xFFF8F6F1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: districtController,
                      decoration: InputDecoration(
                        labelText: "İlçe",
                        filled: true,
                        fillColor: const Color(0xFFF8F6F1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addressController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "Açık Adres (Cadde, Sokak, No, Daire)",
                  filled: true,
                  fillColor: const Color(0xFFF8F6F1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty ||
                        phoneController.text.trim().isEmpty ||
                        cityController.text.trim().isEmpty ||
                        addressController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Lütfen tüm alanları doldurun")),
                      );
                      return;
                    }

                    final newAddress = {
                      'title': titleController.text.trim().isEmpty ? 'Adresim' : titleController.text.trim(),
                      'name': nameController.text.trim(),
                      'phone': phoneController.text.trim(),
                      'city': cityController.text.trim(),
                      'district': districtController.text.trim(),
                      'address': addressController.text.trim(),
                    };

                    setState(() {
                      _addresses.add(newAddress);
                    });
                    await _saveAddressesToStorage();
                    if (!mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Adres başarıyla kaydedildi! 🌿"),
                        backgroundColor: Color(0xFF839577),
                      ),
                    );
                  },
                  child: const Text("Adresi Kaydet", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        title: const Text(
          "Teslimat Adreslerim",
          style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAddressDialog,
        backgroundColor: const Color(0xFF839577),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Yeni Adres Ekle", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _addresses.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 12),
            const Text(
              "Henüz kayıtlı teslimat adresiniz yok 🌿",
              style: TextStyle(color: Colors.grey, fontSize: 15),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577)),
              onPressed: _showAddAddressDialog,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Adres Ekle", style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 80),
        itemCount: _addresses.length,
        itemBuilder: (context, index) {
          final addr = _addresses[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 14,
                      backgroundColor: Color(0xFFE8F5E9),
                      child: Icon(Icons.location_on, color: Color(0xFF839577), size: 16),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      addr['title'] ?? 'Adresim',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF36312E),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                      onPressed: () async {
                        setState(() {
                          _addresses.removeAt(index);
                        });
                        await _saveAddressesToStorage();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Adres silindi")),
                        );
                      },
                    ),
                  ],
                ),
                const Divider(height: 16),
                Text("Alıcı: ${addr['name']}", style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 4),
                Text("Tel: ${addr['phone']}", style: TextStyle(fontSize: 12, color: Colors.grey[700])),
                const SizedBox(height: 4),
                Text(
                  "${addr['address']}\n${addr['district']} / ${addr['city']}",
                  style: TextStyle(fontSize: 12, color: Colors.grey[800]),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
