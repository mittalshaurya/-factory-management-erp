import 'package:flutter/foundation.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';

enum AuthStatus { initializing, signedOut, authenticated, passwordChangeRequired }

class AuthController extends ChangeNotifier {
  AuthController(this.api);
  final ErpApiClient api;
  AuthStatus status = AuthStatus.initializing;
  AccountSummary? account;
  bool busy = false;
  String? errorMessage;
  String get baseUrl => api.baseUrl;

  Future<void> initialize() async {
    try {
      await api.initialize();
      if (!api.hasSession) {
        status = AuthStatus.signedOut;
        return;
      }
      account = await api.currentUser();
      _setStatusFromAccount();
    } on ApiException catch (error) {
      errorMessage = error.message;
      if (error.statusCode == 401) await api.clearSession();
      status = AuthStatus.signedOut;
    } catch (_) {
      errorMessage = 'The saved session could not be restored. Check the API address and try again.';
      status = AuthStatus.signedOut;
    } finally {
      notifyListeners();
    }
  }

  Future<void> signIn({required String baseUrl, required String username, required String password}) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      await api.setBaseUrl(baseUrl);
      account = await api.login(username: username, password: password);
      _setStatusFromAccount();
    } on ApiException catch (error) {
      errorMessage = error.message;
      status = AuthStatus.signedOut;
    } catch (_) {
      errorMessage = 'Sign-in failed. Check the details and try again.';
      status = AuthStatus.signedOut;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      account = await api.changePassword(currentPassword: currentPassword, newPassword: newPassword);
      _setStatusFromAccount();
    } on ApiException catch (error) {
      errorMessage = error.message;
    } catch (_) {
      errorMessage = 'The password could not be changed. Try again.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    busy = true;
    notifyListeners();
    try {
      await api.logout();
    } catch (_) {
      await api.clearSession();
    } finally {
      account = null;
      errorMessage = null;
      status = AuthStatus.signedOut;
      busy = false;
      notifyListeners();
    }
  }

  void _setStatusFromAccount() {
    status = account?.passwordChangeRequired == true
        ? AuthStatus.passwordChangeRequired
        : AuthStatus.authenticated;
  }
}
