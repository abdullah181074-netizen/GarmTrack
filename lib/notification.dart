import 'package:flutter/material.dart';

enum NotificationType { update, reminder, alert }

// Which page a notification opens when you tap it
enum NotificationTarget { none, workers, production, inventory }

class AppNotification {
  final String id;
  final NotificationType type;
  final NotificationTarget target;
  final IconData icon;
  final String title;
  final String message;
  final DateTime createdAt;
  bool isRead;

  AppNotification({
    required this.id,
    required this.type,
    required this.target,
    required this.icon,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });
}


// Every page calls NotificationDatabase.add(...) when something happens.
// The Notification page and the bell badge listen to "changes" and refresh by themselves.
class NotificationDatabase {

  static final List<AppNotification> items = [];

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  // keys of "once only" notifications (e.g. one reminder per batch)
  static final Set<String> onceKeys = {};

  static int counter = 0;

  static const int maxItems = 200;


  static int get unreadCount => items.where((n) => !n.isRead).length;

  static int countOf(NotificationType? type) {
    if (type == null) return items.length;
    return items.where((n) => n.type == type).length;
  }


  static void add({
    required NotificationType type,
    required String title,
    required String message,
    NotificationTarget target = NotificationTarget.none,
    IconData icon = Icons.notifications_none_rounded,
  }) {
    counter++;

    items.insert(
      0,
      AppNotification(
        id: '${DateTime.now().microsecondsSinceEpoch}_$counter',
        type: type,
        target: target,
        icon: icon,
        title: title,
        message: message,
        createdAt: DateTime.now(),
      ),
    );

    if (items.length > maxItems) {
      items.removeRange(maxItems, items.length);
    }

    // deferred: add() can be called while a page is building
    notify(defer: true);
  }


  // Adds the notification only the first time this key is used
  static bool addOnce(
      String key, {
        required NotificationType type,
        required String title,
        required String message,
        NotificationTarget target = NotificationTarget.none,
        IconData icon = Icons.notifications_none_rounded,
      }) {
    if (onceKeys.contains(key)) return false;
    onceKeys.add(key);

    add(type: type, title: title, message: message, target: target, icon: icon);
    return true;
  }


  static void markRead(AppNotification n) {
    if (n.isRead) return;
    n.isRead = true;
    notify();
  }

  static void markAllRead() {
    for (final n in items) {
      n.isRead = true;
    }
    notify();
  }

  static void remove(AppNotification n) {
    items.removeWhere((x) => x.id == n.id);
    notify();
  }

  // used by the UNDO button after deleting
  static void restore(AppNotification n) {
    if (items.any((x) => x.id == n.id)) return;
    items.add(n);
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notify();
  }

  static void clearAll() {
    items.clear();
    notify();
  }


  static void notify({bool defer = false}) {
    if (defer) {
      Future.microtask(() => changes.value++);
    } else {
      changes.value++;
    }
  }
}


class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  static const primaryColor = Color(0xFF15966A);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: NotificationDatabase.markAllRead,
            child: const Text(
              'Read All',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: NotificationDatabase.changes,
        builder: (context, _, __) {
          final list = NotificationDatabase.items;

          if (list.isEmpty) {
            return Center(
              child: Text(
                'No notifications yet',
                style: TextStyle(
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  fontSize: 15,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final n = list[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF262626) : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: n.isRead
                        ? Theme.of(context).dividerColor
                        : primaryColor.withOpacity(0.5),
                  ),
                ),
                child: ListTile(
                  leading: Icon(
                    n.icon,
                    color: n.isRead ? Colors.grey : primaryColor,
                  ),
                  title: Text(
                    n.title,
                    style: TextStyle(
                      fontWeight: n.isRead ? FontWeight.w500 : FontWeight.bold,
                      color: onSurface,
                    ),
                  ),
                  subtitle: Text(
                    n.message,
                    style: TextStyle(
                      color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                    ),
                  ),
                  onTap: () => NotificationDatabase.markRead(n),
                ),
              );
            },
          );
        },
      ),
    );
  }
}