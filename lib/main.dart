// This imports all the standard Material Design widgets
import 'package:flutter/material.dart';

// 1. Import the Firebase core package
import 'package:firebase_core/firebase_core.dart'; 
// 2. Import the auto-generated Firebase options file
import 'firebase_options.dart'; 

// 1. Import the native splash package
import 'package:flutter_native_splash/flutter_native_splash.dart'; 

import 'package:ecommerce_app/screens/auth_wrapper.dart';
import 'package:ecommerce_app/providers/cart_provider.dart'; // 1. ADD THIS
import 'package:provider/provider.dart'; // 2. ADD THIS
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';

const Color kRichBlack = Color(0xFF121212);
const Color kDeepRed = Color(0xFFC62828);
const Color kAccentRed = Color(0xFFFF5252);
const Color kDarkGray = Color(0xFF1F1F1F);
const Color kLightGray = Color(0xFF2C2C2C);
  
void main() async {
  // 1. Preserve the splash screen
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  
  // 2. Initialize Firebase (from Module 1)
  await Firebase.initializeApp(
    // 4. Use the options from our generated file
    options: DefaultFirebaseOptions.currentPlatform, 
  );
  
  // 3. Set web persistence to keep users logged in across reloads
  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
  }

  // 4. Create the CartProvider BEFORE runApp to avoid splash deadlocks
  final cartProvider = CartProvider();
  cartProvider.initializeAuthListener();

  // 5. Provide the already-created instance using ChangeNotifierProvider.value
  runApp(
    ChangeNotifierProvider.value(
      value: cartProvider,
      child: const MyApp(),
    ),
  );

  // 6. Remove the splash screen after app is ready
  FlutterNativeSplash.remove(); 
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, 
      title: 'eCommerce App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: kDeepRed,
          brightness: Brightness.dark,
          primary: kDeepRed,
          onPrimary: Colors.white,
          secondary: kAccentRed,
          background: kRichBlack,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: kRichBlack,
        textTheme: GoogleFonts.latoTextTheme(
          Theme.of(context).textTheme.apply(bodyColor: Colors.white),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kDeepRed,
            foregroundColor: Colors.white,
            padding:
                const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[600]!),
          ),
          fillColor: kLightGray,
          filled: true,
          labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kDeepRed, width: 2),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          color: kLightGray,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: kDarkGray,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
      ),
      home: const AuthWrapper(), 
    );
  }
}