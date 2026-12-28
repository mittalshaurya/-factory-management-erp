import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_localization.dart';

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
  late final AppLocaleController _localeController;

  @override
  void initState() {
    super.initState();
    _localeController = AppLocaleController();
    _api = ErpApiClient();
    _auth = AuthController(_api);
    unawaited(_auth.initialize());
  }

  @override
  void dispose() {
    _localeController.dispose();
    _auth.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _localeController,
      builder: (context, _) => AppLocaleScope(
        controller: _localeController,
        child: MaterialApp(
          title: 'Factory ERP Client POC',
          locale: _localeController.locale,
          supportedLocales: const <Locale>[Locale('en'), Locale('hi')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF52786F)),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF7F8F6),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF7F8F6),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
            ),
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
        ),
      ),
    );
  }
}
