import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'app_settings.dart';


class SettingsScreen extends StatefulWidget{
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState()=> SettingsScreenState();
}

class SettingsScreenState extends State<SettingsScreen>{

  @override
  void initState(){
    super.initState();
    loadingRegisteredGarmentsName();
  }

  static const Color primaryGreen = Color(0xFF15966A);

  Future<void> loadingRegisteredGarmentsName() async{
    final user = FirebaseAuth.instance.currentUser;

    if(user == null) return;

    try{
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      final data = doc.data();

      final registeredName = (data?['garmentsName'] ?? data?['garmentName'] ?? data?['companyName'] ?? '')
          .toString()
          .trim();

      if(registeredName.isNotEmpty){
        AppSettings.garmentsName.value = registeredName;
      }

    } catch (e){
      debugPrint('Failed to load garments name: $e');
    }
  }


  Future<void> saveGarmentsNameToFirestore(String newName) async{
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null) return;

    await FirebaseFirestore.instance.collection('users').doc(uid).set({'garmentsName' : newName.trim()} , SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context){

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final subtleText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(

      body: ListView(
        padding: const EdgeInsets.all(16),

        children: [

          sectionCard(
            cardColor : cardBg,
            title: 'Preferences',

            children : [
              ValueListenableBuilder<ThemeMode>(
                valueListenable: AppSettings.themeMode,

                builder: (context , mode , _ ){

                  final darkOn = mode == ThemeMode.dark;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,

                    leading: Icon(
                      darkOn ? Icons.dark_mode : Icons.contrast,
                      color: darkOn ? const Color(0xFF2EE59D) : Colors.black87,
                    ),

                    title: const Text(
                      'Dark Mode',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),

                    trailing: Switch(
                        value: darkOn,
                        activeColor: Colors.white,
                        activeTrackColor: primaryGreen,
                        onChanged: (val){
                          AppSettings.themeMode.value = val ? ThemeMode.dark : ThemeMode.light;
                        },
                    ),
                  );
              },
              ),
            ],
          ),


          const SizedBox(height: 16),

          sectionCard(
            cardColor: cardBg,
            title: 'Garment Management',

            children: [

              ValueListenableBuilder<String>(
                valueListenable: AppSettings.garmentsName,

                builder: (context , name , _){
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.person_outline),
                    title: const Text('Garments Profile'),
                    subtitle: Text(name , style: TextStyle(color: subtleText)),
                    trailing: const Icon(Icons.chevron_right),

                    onTap: () => editTextDialog(
                      context,
                      title: 'Garments Name',
                      initialValue: name,
                      onSave: (v) {
                        AppSettings.garmentsName.value = v;
                        saveGarmentsNameToFirestore(v);
                      },
                    ),
                  );
                },
              ),


              const Divider(height: 1),

              ValueListenableBuilder<String>(
                valueListenable: AppSettings.quantityUnit,
                builder: (context , unit , _){
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text('Production Units ($unit)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: (){
                      AppSettings.quantityUnit.value = unit == 'Dozen' ? 'Pieces' : 'Dozen';
                    },
                  );
                },
              ),

              const Divider(height: 1),

              ValueListenableBuilder<String>(
                valueListenable: AppSettings.batchPrefix,
                builder: (context, prefix , _){
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.tag),
                    title: const Text('Batch Prefix'),
                    subtitle: Text(prefix , style: TextStyle(color: subtleText)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => editTextDialog(
                      context,
                      title: 'Batch Prefix',
                      initialValue : prefix,
                      onSave : (v) => AppSettings.batchPrefix.value = v,
                    ),
                  );
                },
              ),

              const Divider(height: 1),

              ValueListenableBuilder<bool>(
                valueListenable: AppSettings.autoArchiveCompleted,
                builder: (context , autoArch , _){
                  return SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.archive_outlined),
                    title: const Text('Auto-Archive Completed'),
                    subtitle: Text('Hide Completed Orders' , style: TextStyle(fontSize: 12 , color: subtleText)),

                    value: autoArch,
                    activeColor: primaryGreen,
                    onChanged: (val) => AppSettings.autoArchiveCompleted.value = val,
                  );
                },
              ),

              const Divider(height: 1),

              ValueListenableBuilder<bool>(
                valueListenable: AppSettings.overdueAlerts,

                builder: (context, alertsOn , _){
                  return SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.notifications_none),
                    title: const Text('Notification'),
                    subtitle: Text(
                      alertsOn ? 'Overdue batch alerts enabled' : 'Alerts muted',
                      style: TextStyle(fontSize: 12, color: subtleText),
                    ),

                    value: alertsOn,
                    activeColor: primaryGreen,
                    onChanged: (val) => AppSettings.overdueAlerts.value = val,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget sectionCard({
    required Color cardColor,
    required String title,
    required List<Widget> children,
  }) {

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0,3),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }


  Future<void> editTextDialog(
      BuildContext context , {
        required String title,
        required String initialValue,
        required ValueChanged<String> onSave,
  }) async {

    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Edit $title'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: title),
          ),

          actions: [
            TextButton(
                onPressed: ()=> Navigator.pop(ctx),
                child: const Text('Cancel'),
            ),

            ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
                onPressed: () => Navigator.pop(ctx, controller.text.trim()),
                child: const Text('Save' , style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
    );

    if(result != null && result.isNotEmpty){
      onSave(result);
    }
  }

}