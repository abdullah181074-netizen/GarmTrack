import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:garmentstrack/firebase_options.dart';
import 'splash.dart';
import 'app_settings.dart';   //new add


void main() async {

  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context){
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeMode,

      builder: (context , currentMode , _){
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            brightness: Brightness.light,
            primaryColor: const Color(0xFF15966A),
            scaffoldBackgroundColor: const Color(0xFFF5F7F8),
            cardColor: Colors.white,
            colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF15966A),
              brightness: Brightness.light,
            ),
          ),

          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primaryColor: const Color(0xFF15966A),
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E1E1E),
            colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF15966A),
              brightness: Brightness.dark,
            ),
          ),

          home: const Splash(),
        );
      },
    );
  }
}




