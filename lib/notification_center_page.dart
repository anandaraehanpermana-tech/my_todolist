
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================
// MODEL NOTIFIKASI
// ============================================================

class AppNotification {
  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    this.createdAt,
  });

  factory AppNotification.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final timestamp = data['createdAt'];

    return AppNotification(
      id: doc.id,
      title: data['title']?.toString() ?? 'Notifikasi',
      message: data['message']?.toString() ?? '',
      type: data['type']?.toString() ?? 'system',
      isRead: data['isRead'] == true,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }
}

// ============================================================
// NOTIFICATION CENTER SERVICE
// ============================================================

class NotificationCenterService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _notificationRef {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('notifications');
  }

  Future<void> addNotification({
    required String title,
    required String message,
    String type = 'system',
  }) async {
    await _notificationRef.add({
      'title': title,
      'message': message,
      'type': type,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<AppNotification>> watchNotifications() {
    if (_auth.currentUser == null) {
      return Stream.value([]);
    }

    return _notificationRef
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(AppNotification.fromDocument)
              .toList(),
        );
  }

  Future<void> markAsRead(String id) async {
    await _notificationRef.doc(id).update({
      'isRead': true,
    });
  }

  Future<void> markAllAsRead(
    List<AppNotification> notifications,
  ) async {
    final unread = notifications
        .where((notification) => !notification.isRead)
        .toList();

    for (var i = 0; i < unread.length; i += 450) {
      final batch = _firestore.batch();

      final end = (i + 450 < unread.length)
          ? i + 450
          : unread.length;

      for (final notification in unread.sublist(i, end)) {
        batch.update(
          _notificationRef.doc(notification.id),
          {'isRead': true},
        );
      }

      await batch.commit();
    }
  }

  Future<void> deleteNotification(String id) async {
    await _notificationRef.doc(id).delete();
  }

  Future<void> clearAll() async {
    final snapshot = await _notificationRef.limit(450).get();

    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();

    if (snapshot.docs.length == 450) {
      await clearAll();
    }
  }
}

// ============================================================
// NOTIFICATION CENTER PAGE
// ============================================================

class NotificationCenterPage extends StatefulWidget {
  const NotificationCenterPage({super.key});

  @override
  State<NotificationCenterPage> createState() =>
      _NotificationCenterPageState();
}

class _NotificationCenterPageState
    extends State<NotificationCenterPage> {
  final NotificationCenterService _service =
      NotificationCenterService();

  static const Color _background = Color(0xFF0D0D12);
  static const Color _surface = Color(0xFF1A1A20);
  static const Color _primary = Color(0xFFEF3340);
  static const Color _muted = Color(0xFF9999A5);

  IconData _iconForType(String type) {
    switch (type) {
      case 'task_completed':
        return Icons.task_alt_rounded;
      case 'task_reminder':
        return Icons.alarm_rounded;
      case 'achievement':
        return Icons.emoji_events_rounded;
      case 'focus':
        return Icons.timer_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  String _timeLabel(DateTime? date) {
    if (date == null) return 'Baru saja';

    final difference = DateTime.now().difference(date);

    if (difference.inMinutes < 1) return 'Baru saja';

    if (difference.inHours < 1) {
      return '${difference.inMinutes} menit lalu';
    }

    if (difference.inDays < 1) {
      return '${difference.inHours} jam lalu';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _markAll(
    List<AppNotification> notifications,
  ) async {
    try {
      await _service.markAllAsRead(notifications);
    } catch (e) {
      _showMessage('Gagal memperbarui notifikasi.');
    }
  }

  Future<void> _clearAll() async {
    try {
      await _service.clearAll();

      if (mounted) {
        _showMessage('Semua notifikasi berhasil dihapus.');
      }
    } catch (e) {
      _showMessage('Gagal menghapus notifikasi.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Notification Center',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: _service.watchNotifications(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Gagal memuat notifikasi.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _primary),
            );
          }

          final notifications = snapshot.data ?? [];

          final unreadCount = notifications
              .where((notification) => !notification.isRead)
              .length;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$unreadCount belum dibaca',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (unreadCount > 0)
                      TextButton(
                        onPressed: () => _markAll(notifications),
                        child: const Text(
                          'Tandai semua dibaca',
                          style: TextStyle(color: _primary),
                        ),
                      ),
                    if (notifications.isNotEmpty)
                      IconButton(
                        tooltip: 'Hapus semua',
                        onPressed: _clearAll,
                        icon: const Icon(
                          Icons.delete_sweep_rounded,
                          color: _muted,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: notifications.isEmpty
                    ? _emptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: notifications.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 9),
                        itemBuilder: (context, index) {
                          final notification = notifications[index];

                          return Dismissible(
                            key: ValueKey(notification.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: _primary,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.delete_outline,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) {
                              _service
                                  .deleteNotification(notification.id)
                                  .catchError((_) {
                                _showMessage(
                                  'Gagal menghapus notifikasi.',
                                );
                              });
                            },
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                if (!notification.isRead) {
                                  _service
                                      .markAsRead(notification.id)
                                      .catchError((_) {
                                    _showMessage(
                                      'Gagal memperbarui notifikasi.',
                                    );
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: notification.isRead
                                      ? _surface
                                      : const Color(0xFF292027),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: notification.isRead
                                        ? Colors.white10
                                        : _primary.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 43,
                                      height: 43,
                                      decoration: BoxDecoration(
                                        color: _primary.withValues(alpha: 0.13),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _iconForType(notification.type),
                                        color: _primary,
                                      ),
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  notification.title,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              if (!notification.isRead)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: _primary,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            notification.message,
                                            style: const TextStyle(
                                              color: _muted,
                                              fontSize: 12,
                                              height: 1.5,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _timeLabel(notification.createdAt),
                                            style: const TextStyle(
                                              color: _muted,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 65,
            color: Colors.white.withValues(alpha: 0.25),
          ),
          const SizedBox(height: 15),
          const Text(
            'Belum ada notifikasi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Aktivitas aplikasi akan muncul di sini.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
