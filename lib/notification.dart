import 'package:flutter/material.dart';


enum NotificationType{update , reminder , alert}

enum NotificationTarget {none , workers , production , inventory}


class AppNotification {
  final String id;
  final NotificationType type;
  final NotificationTarget target;
  final IconData icon;
  final String title;
  final String message;
  final DateTime createAt;
  bool isRead;



  AppNotification({
    required this.id,
    required this.type,
    required this.target,
    required this.icon,
    required this.title,
    required this.message,
    required this.createAt,
    this.isRead = false,
});
}



class NotificationDatabase{

  static final List<AppNotification> items = [];

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);


  static final Set<String> oneckeys = {};

  static int counter = 0;

  static const int maxItems = 200;

  static bool dotDismissed = false;

  static int get unreadCount => items.where((n)=> !n.isRead).length;

  static int countOf(NotificationType? type){
    if(type == null)
      return items.length;

    return items.where((n)=> n.type == type).length;
  }



  static void add({
    required NotificationType type,
    required String title,
    required String message,

    NotificationTarget target = NotificationTarget.none,
    IconData icon = Icons.notifications_none_rounded,
}){
    counter++;

    items.insert(
      0,
      AppNotification(
          id: '${DateTime.now().millisecondsSinceEpoch}_$counter',
          type: type,
          target: target,
          icon: icon,
          title: title,
          message: message,
          createAt: DateTime.now(),
      ),
    );


    if(items.length > maxItems){
      items.removeRange(maxItems, items.length);
    }

    dotDismissed  = false;

    notify(defer: true);

  }


  static bool addOnce(
      String key, {
        required NotificationType type,
        required String title,
        required String message,
        NotificationTarget target = NotificationTarget.none,
        IconData icon = Icons.notifications_none_rounded,
  }) {

    if(oneckeys.contains(key)) return false;
    oneckeys.add(key);


    add(type: type , title: title , message:  message , target: target , icon:  icon);
    return true;
  }

  static void dismisseDot(){
    if(dotDismissed) return;

    dotDismissed = true;
    notify(defer: true);
  }

  static void markRead(AppNotification n){
    if(n.isRead) return;
    n.isRead = true;
    notify();
  }

  static void markAllRead(){
    for(final n in items){
      n.isRead = true;
    }
    notify();
  }

  static void remove(AppNotification n){
    items.removeWhere((x)=> x.id == n.id);
    notify();
  }


  static void restore(AppNotification n){
    if(items.any((x) => x.id == n.id)) return;

    items.add(n);

    items.sort((a,b) => b.createAt.compareTo(a.createAt));

    notify();
  }


  static void clearAll(){
    items.clear();
    notify();
  }

  static void toggleRead(AppNotification n) {
    n.isRead = !n.isRead;
    notify();
  }


  static void notify({bool defer = false}){
    if(defer){
      Future.microtask(() => changes.value++);
    }
    else{
      changes.value++;
    }
  }

}



class NotificationScreen extends StatefulWidget{

  const NotificationScreen({super.key});


  @override
  State<NotificationScreen> createState()=> NotificationScreenState();

}



class NotificationScreenState extends State<NotificationScreen>{

  static const primaryColor = Color(0xFF15966A);

  @override
  Widget build(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;


    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,

        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white , fontWeight: FontWeight.bold),
        ),
        centerTitle: true,

        actions: [
          TextButton(
              onPressed: NotificationDatabase.markAllRead,
              child: const Text(
                'Read All',
                style: TextStyle(color: Colors.white , fontWeight: FontWeight.w600),
              ),
          ),
        ],
      ),


      body: ValueListenableBuilder<int>(
        valueListenable: NotificationDatabase.changes,

        builder: (context , _ , __){
          final list = NotificationDatabase.items;

          if(list.isEmpty){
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
            itemBuilder: (context , index){
              final n = list[index];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade900 : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: n.isRead ? Theme.of(context).dividerColor : primaryColor.withOpacity(0.5),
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
                      fontWeight: n.isRead ? FontWeight.w300 : FontWeight.bold,
                      color: n.isRead ? Colors.grey.shade600 : onSurface,
                    ),
                  ),


                  subtitle: Text(
                    n.message,
                    style: TextStyle(
                      fontWeight: n.isRead ? FontWeight.w300 : FontWeight.bold,
                      color: isDark ? Colors.grey.shade600 : Colors.grey.shade900,
                    ),
                  ),

                  onTap: () => NotificationDatabase.markRead(n),

                  //onTap: () => NotificationDatabase.toggleRead(n),


                ),
              );
            },
          );
        },
      ),
    );
  }
}