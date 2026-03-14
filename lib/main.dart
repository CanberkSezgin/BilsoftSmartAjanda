import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/services/api_service.dart';
import 'screens/login_screen.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// Global Tema Renk Yöneticisi
ValueNotifier<Color> temaRengi = ValueNotifier(Colors.blue);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Kayıtlı tema rengini oku
  final prefs = await SharedPreferences.getInstance();
  final kayitliRenk = prefs.getInt('temaRengi');
  if (kayitliRenk != null) {
    temaRengi.value = Color(kayitliRenk);
  }
  
  // Zaman dilimlerini başlat
  tz.initializeTimeZones();
  try {
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
  } catch (e) {
    print('Zaman dilimi hatası: $e');
  }
  
  // Bildirim ayarları
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
      
  final LinuxInitializationSettings initializationSettingsLinux =
      LinuxInitializationSettings(defaultActionName: 'Open notification');
      
  final InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
    linux: initializationSettingsLinux,
  );
  
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  ApiService().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: temaRengi,
      builder: (context, renk, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Bilsoft Ajanda',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: renk),
            useMaterial3: true,
          ),
          home: const LoginScreen(),
        );
      },
    );
  }
}
