import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'repositories/firestore_inscricao_repository.dart';
import 'repositories/in_memory_inscricao_repository.dart';
import 'repositories/inscricao_repository.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var isFirebaseConnected = false;
  if (DefaultFirebaseOptions.isConfigured) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.web);
      isFirebaseConnected = true;
    } catch (e, stackTrace) {
      debugPrint('Falha ao inicializar o Firebase: $e\n$stackTrace');
      isFirebaseConnected = false;
    }
  }

  final InscricaoRepository repository = isFirebaseConnected
      ? FirestoreInscricaoRepository()
      : InMemoryInscricaoRepository();

  runApp(
    ProuniApp(
      repository: repository,
      isFirebaseConnected: isFirebaseConnected,
    ),
  );
}

class ProuniApp extends StatelessWidget {
  const ProuniApp({
    super.key,
    required this.repository,
    required this.isFirebaseConnected,
  });

  final InscricaoRepository repository;
  final bool isFirebaseConnected;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prouni — Gestão de Inscrições (DSI)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B3D91),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0F172A),
          elevation: 0,
          scrolledUnderElevation: 1,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Color(0xFF0B3D91),
              width: 1.8,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.red.shade600),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Colors.red.shade700,
              width: 1.8,
            ),
          ),
        ),
      ),
      home: HomeScreen(
        repository: repository,
        isFirebaseConnected: isFirebaseConnected,
      ),
    );
  }
}
