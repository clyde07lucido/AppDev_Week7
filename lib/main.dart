import 'package:material_ui/material_ui.dart';
import 'screens/login_screen.dart';
import 'services/cloud_service.dart';
import 'services/notification_service.dart';
import 'utils/colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase(); // Week 6 - Activity 4: Firebase.initializeApp()
  await notificationService.init(); // Week 6 - Activity 5
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return MaterialApp(
      title: 'LPU Smart Campus Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: lpuRed).copyWith(
          primary: lpuRed,
          secondary: lpuGold,
          surface: lpuWhite,
        ),
        scaffoldBackgroundColor: lpuSurface,
        appBarTheme: const AppBarTheme(
          backgroundColor: lpuRed,
          foregroundColor: lpuWhite,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: lpuWhite,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: lpuRed,
            foregroundColor: lpuWhite,
            minimumSize: const Size.fromHeight(48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            elevation: 0,
            shape: buttonShape,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: lpuRed,
            minimumSize: const Size.fromHeight(48),
            side: const BorderSide(color: Color(0x55B5121B)),
            shape: buttonShape,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: lpuWhite,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE1EA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE1EA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: lpuRed, width: 1.6),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: lpuWhite,
          indicatorColor: lpuRedLight,
          elevation: 8,
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const LoginScreen(), // Week 6: fingerprint first, then the dashboard
    );
  }
}
