import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/theme_provider.dart';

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
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        title: Text("Bildirimlerim", style: TextStyle(color: AppColors.text(context), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.text(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _notifications.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined, size: 64, color: AppColors.subtext(context)),
            const SizedBox(height: 12),
            Text("Henüz bir bildiriminiz yok.", style: TextStyle(color: AppColors.subtext(context), fontSize: 15)),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _fetchNotifications,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _notifications.length,
          itemBuilder: (context, index) {
            final notif = _notifications[index];
            final bool isRead = notif['is_read'] ?? false;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: BorderRadius.circular(20),
                border: isRead ? null : Border.all(color: const Color(0xFF839577).withOpacity(0.5)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: isRead ? (isDark ? Colors.white12 : const Color(0xFFF4F1EA)) : const Color(0xFF839577).withOpacity(0.2),
                    child: Icon(Icons.notifications_active, color: isRead ? Colors.grey : const Color(0xFF839577), size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notif['title'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.text(context))),
                        const SizedBox(height: 4),
                        Text(notif['message'] ?? '', style: TextStyle(fontSize: 12, color: AppColors.subtext(context), height: 1.4)),
                      ],
                    ),
                  ),
                  if (!isRead)
                    IconButton(
                      icon: const Icon(Icons.check_circle_outline, color: Color(0xFF839577), size: 20),
                      onPressed: () => _markRead(notif['id']),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
