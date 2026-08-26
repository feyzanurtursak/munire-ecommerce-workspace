import 'package:flutter/material.dart';
import '../../../../core/network/dio_client.dart';

class NotificationsView extends StatefulWidget {
  const NotificationsView({Key? key}) : super(key: key);

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  final DioClient _dioClient = DioClient();
  List<dynamic> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    try {
      final res = await _dioClient.get('/notifications/');
      if (res.statusCode == 200) {
        setState(() {
          _notifications = res.data;
          _isLoading = false;
        });
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markRead(int id) async {
    try {
      await _dioClient.dio.put('/notifications/$id/read');
      _fetchNotifications();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        title: const Text("Bildirimlerim", style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _notifications.isEmpty
          ? const Center(
        child: Text("Henüz bir bildiriminiz yok 🌿", style: TextStyle(color: Colors.grey, fontSize: 15)),
      )
          : RefreshIndicator(
        onRefresh: _fetchNotifications,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _notifications.length,
          itemBuilder: (context, index) {
            final notif = _notifications[index];
            final bool isRead = notif['is_read'] ?? false;
            return Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
              color: isRead ? Colors.white : const Color(0xFFF0F5EC),
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF839577).withOpacity(0.15),
                  child: const Icon(Icons.notifications_active, color: Color(0xFF839577)),
                ),
                title: Text(
                  notif['title'] ?? '',
                  style: TextStyle(
                    fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                    color: const Color(0xFF36312E),
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(notif['message'] ?? '', style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                ),
                onTap: () {
                  if (!isRead) _markRead(notif['id']);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
