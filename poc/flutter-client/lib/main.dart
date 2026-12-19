import 'dart:async';

import 'package:flutter/material.dart';

import 'api/erp_api_client.dart';
import 'auth/auth_controller.dart';
import 'screens/auth_pages.dart';
import 'screens/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FactoryClientPocApp());
}

class FactoryClientPocApp extends StatefulWidget {
  const FactoryClientPocApp({super.key});
  @override
  State<FactoryClientPocApp> createState() => _FactoryClientPocAppState();
}

class _FactoryClientPocAppState extends State<FactoryClientPocApp> {
  late final ErpApiClient _api;
  late final AuthController _auth;

  @override
  void initState() {
    super.initState();
    _api = ErpApiClient();
    _auth = AuthController(_api);
    unawaited(_auth.initialize());
  }

  @override
  void dispose() {
    _auth.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Factory ERP Client POC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF174B72)),
        useMaterial3: true,
      ),
      home: AnimatedBuilder(
        animation: _auth,
        builder: (context, _) => switch (_auth.status) {
          AuthStatus.initializing => const Scaffold(body: Center(child: CircularProgressIndicator())),
          AuthStatus.signedOut => SignInPage(auth: _auth),
          AuthStatus.passwordChangeRequired => ChangePasswordPage(auth: _auth),
          AuthStatus.authenticated => HomePage(auth: _auth),
        },
      ),
    );
  }
}
