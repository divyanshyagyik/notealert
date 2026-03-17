import 'package:notealert/api/firebase_api.dart';
import 'package:notealert/services/AdMobService.dart';
import 'package:notealert/services/notification_service.dart';
import 'package:notealert/services/payment_service.dart';
import 'package:notealert/views/email_auth/sign_in_page.dart';
import 'package:notealert/views/notes_home_page.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'controllers/auth_controller.dart';
import 'controllers/note_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AdMobService.initialize();

  // Initialize local notifications
  await NotificationService().init();

  // Initialize GetX controllers
  Get.put(AuthController());
  Get.put(NoteController());
  Get.put(PaymentService());

  // Firebase Cloud Messaging
  await FirebaseApi().initNotifications();

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF7C3AED),
        scaffoldBackgroundColor: const Color(0xFF0F0C29),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C3AED),
          secondary: Color(0xFF3B82F6),
          surface: Color(0xFF302B63),
        ),
        fontFamily: 'Sans-serif',
      ),
      title: 'NoteAlert',
      home: AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    return Obx(() {
      return authController.firebaseUser.value != null
          ? NotesHomePage()
          : SignInPage();
    });
  }
}
