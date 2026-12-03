import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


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


  Map<String , dynamic> toMap(String uid){
    return {
      'ownerUid' : uid,
      'type' : type.name,
      'target' : target.name,
      'iconCodePoint' : icon.codePoint,
      'iconFontFamily' : icon.fontFamily,
      'title' : title,
      'message' : message,
      'createdAt' : Timestamp.fromDate(createAt),
      'isRead' : isRead,
    };
  }

  factory AppNotification.fromFireStore(
      DocumentSnapshot<Map<String , dynamic>> doc){

    final data = doc.data()!;

    final type = NotificationType.values.firstWhere(
            (e) => e.name == data['type'],
            orElse: () => NotificationType.update,
    );


    final target = NotificationTarget.values.firstWhere(
        (e) => e.name == data['target'],
        orElse: ()=> NotificationTarget.none,
    );

    final timestamp = data['createdAt'] as Timestamp?;

    return AppNotification(
        id: doc.id,
        type: type,
        target: target,
        icon: IconData(
          (data['iconCodePoint'] as num?)?.toInt()
              ?? Icons.notifications_none_rounded.codePoint,
          fontFamily: data['iconFontFamily'] as String? ?? 'MaterialIcons',
          fontPackage: data['iconFontPackage'] as String?,
        ),
        title: data['title'] ?? '',
        message: data['message'] ?? '',
        createAt: timestamp?.toDate() ?? DateTime.now(),

        isRead: data['isRead'] ?? false,
    );

  }

}



class NotificationDatabase{

  static final List<AppNotification> items = [];

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);


  static final Set<String> oneckeys = {};

  static int counter = 0;

  static const int maxItems = 200;

  static bool dotDismissed = false;


  static StreamSubscription<QuerySnapshot<Map<String ,dynamic>>>? notificationSubscription;

  static int get unreadCount => items.where((n)=> !n.isRead).length;

  static int countOf(NotificationType? type){
    if(type == null)
      return items.length;

    return items.where((n)=> n.type == type).length;
  }



  static void startListening(){
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null) return;

    notificationSubscription?.cancel();

    notificationSubscription = FirebaseFirestore.instance.collection('notification').where('ownerUid' , isEqualTo: uid).snapshots().listen((snapshot){
      items.clear();

      for(final doc in snapshot.docs){
        items.add(AppNotification.fromFireStore(doc));
      }


      items.sort(
          (a,b) => b.createAt.compareTo(a.createAt),
      );

      if(items.length > maxItems){
        items.removeRange(maxItems, items.length);
      }

      notify();


    }, onError: (error){
      debugPrint('Notification loading error: $error');
    }

    );
  }


  static Future<void> stopListening() async{
    await notificationSubscription?.cancel();
    notificationSubscription = null;
  }



  static Future<void> add({
    required NotificationType type,
    required String title,
    required String message,

    NotificationTarget target = NotificationTarget.none,
    IconData icon = Icons.notifications_none_rounded,
}) async {


    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null) return;

    final docRef = FirebaseFirestore.instance.collection('notification').doc();

    final notification = AppNotification(
        id: docRef.id,
        type: type,
        target: target,
        icon: icon,
        title: title,
        message: message,
        createAt: DateTime.now(),
    );

    try{

      await docRef.set(notification.toMap(uid));

      items.insert(0, notification);

      if(items.length > maxItems){
        items.removeRange(maxItems, items.length);
      }

      dotDismissed = false;

      notify();
    } catch (e) {
      debugPrint('Failed to save notification : $e');
      rethrow;
    }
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

    unawaited(
        add(
            type: type ,
            title: title ,
            message:  message ,
            target: target ,
            icon:  icon,
        ).catchError((e){
          debugPrint('Add once error: $e');
        }),
    );

    return true;
  }

  static void dismisseDot(){
    if(dotDismissed) return;

    dotDismissed = true;
    notify();
  }

  static Future<void> markRead(AppNotification n) async{
    if(n.isRead) return;

    final oldValue = n.isRead;

    n.isRead = true;
    notify();

    try{
      await FirebaseFirestore.instance.collection('notification').doc(n.id).update({'isRead' : true});
    } catch (e){
      n.isRead = oldValue;
      notify();

      debugPrint('Mark read error: $e');
    }
  }

  static Future<void> markAllRead() async{

    final batch = FirebaseFirestore.instance.batch();

    for(final n in items){
      if(!n.isRead){
        n.isRead = true;

        final ref = FirebaseFirestore.instance.collection('notification').doc(n.id);

        batch.update(ref, {'isRead' : true});
      }
    }
    notify();

    try{
      await batch.commit();
    } catch (e){
      debugPrint('Mark all read error: $e');
    }
  }

  static Future<void> remove(AppNotification n) async{

    items.removeWhere((x)=> x.id == n.id);
    notify();

    try{
      await FirebaseFirestore.instance.collection('notification').doc(n.id).delete();
    } catch (e) {
      debugPrint('Delete notification error : $e');
    }
  }


  static Future<void> restore(AppNotification n) async{
    if(items.any((x) => x.id == n.id)) return;

    items.add(n);

    items.sort((a,b) => b.createAt.compareTo(a.createAt));

    notify();

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null)return;

    try{
      await FirebaseFirestore.instance.collection('notification').doc(n.id).set(n.toMap(uid));
    } catch (e) {
      debugPrint('Restore notification error : $e');
    }
  }


  static Future<void> clearAll() async{

    final batch = FirebaseFirestore.instance.batch();

    for(final n in items){

      final ref = FirebaseFirestore.instance.collection('notification').doc(n.id);

      batch.delete(ref);
    }
    items.clear();
    notify();

    try{
      await batch.commit();
    } catch (e) {
      debugPrint('Clear all error: $e');
    }
  }

  static Future<void> toggleRead(AppNotification n) async{
    n.isRead = !n.isRead;
    notify();

    try{
      await FirebaseFirestore.instance.collection('notification').doc(n.id).update({'isRead' : n.isRead});
    } catch (e) {
      debugPrint('Toggle read error: $e');
    }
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
  void initState(){
    super.initState();

    NotificationDatabase.startListening();
  }

  @override
  void dispose(){
    NotificationDatabase.stopListening();
    super.dispose();
  }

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
                ),
              );
            },
          );
        },
      ),
    );
  }
}