import 'package:flutter/material.dart';

import 'core/core.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  // Necesario antes de cualquier await previo a runApp.
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseCliente.inicializar();
  runApp(const AutoMarketApp());
}

class AutoMarketApp extends StatelessWidget {
  const AutoMarketApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AutoMarket - Plataforma',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFFF5F6F8),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
