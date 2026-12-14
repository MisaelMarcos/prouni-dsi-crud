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
          seedColor: const Color(0xFF0D47A1),
          brightness: Brightness.light,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: HomeScreen(
        repository: repository,
        isFirebaseConnected: isFirebaseConnected,
      ),
    );
  }
}
