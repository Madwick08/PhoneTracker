import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/fcm_service.dart';
import '../services/background_service.dart';
import '../models/user_model.dart';
import '../core/constants/app_constants.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final FcmService _fcmService = FcmService();
  final BackgroundService _backgroundService = BackgroundService();

  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isInitialized = false;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _user != null;
  bool get isInitialized => _isInitialized;
  String? get userId => _authService.currentUser?.uid;

  AuthProvider() {
    _listenToAuthChanges();
  }

  void _listenToAuthChanges() {
    _authService.authStateChanges.listen((User? firebaseUser) async {
      if (firebaseUser != null) {
        _user = await _authService.getUserModel(firebaseUser.uid);
        if (_user != null) {
          await _onLoginSuccess(_user!);
        }
      } else {
        _user = null;
      }
      _isInitialized = true;
      notifyListeners();
    });
  }

  Future<void> _onLoginSuccess(UserModel user) async {
    // Save user info locally
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefUserId, user.id);
    await prefs.setString(AppConstants.prefUserEmail, user.email);
    await prefs.setString(AppConstants.prefUserName, user.name);
    await prefs.setBool(AppConstants.prefIsLoggedIn, true);

    // Update FCM token
    final token = await _fcmService.getToken();
    if (token != null) {
      await _firestoreService.updateFcmToken(user.id, token);
      // Listen for token refresh
      _fcmService.tokenRefreshStream.listen((newToken) {
        _firestoreService.updateFcmToken(user.id, newToken);
      });
    }

    // Start background location service
    await _backgroundService.startLocationUpdates(user.id);
  }

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _user = await _authService.registerWithEmail(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );
      if (_user != null) {
        await _onLoginSuccess(_user!);
        notifyListeners();
        return true;
      }
      _setError('Registration failed. Please try again.');
      return false;
    } on Exception catch (e) {
      _setError(_parseError(e.toString()));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _user = await _authService.loginWithEmail(
          email: email, password: password);
      if (_user != null) {
        await _onLoginSuccess(_user!);
        notifyListeners();
        return true;
      }
      _setError('Login failed. Please try again.');
      return false;
    } on Exception catch (e) {
      _setError(_parseError(e.toString()));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> loginWithGoogle() async {
    _setLoading(true);
    try {
      _user = await _authService.signInWithGoogle();
      if (_user != null) {
        await _onLoginSuccess(_user!);
        notifyListeners();
        return true;
      }
      _setError('Google sign-in failed. Please try again.');
      return false;
    } on Exception catch (e) {
      _setError(_parseError(e.toString()));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _backgroundService.cancelAll();
      await _authService.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      _user = null;
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshUser() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;
    _user = await _authService.getUserModel(uid);
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _errorMessage = msg;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _parseError(String raw) {
    if (raw.contains('user-not-found')) return 'No account found with this email';
    if (raw.contains('wrong-password')) return 'Incorrect password';
    if (raw.contains('email-already-in-use')) return 'Email already registered';
    if (raw.contains('weak-password')) return 'Password too weak (min 6 chars)';
    if (raw.contains('invalid-email')) return 'Invalid email address';
    if (raw.contains('network-request-failed')) return 'No internet connection';
    return 'Something went wrong. Please try again';
  }
}
