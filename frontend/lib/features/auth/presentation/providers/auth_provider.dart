// lib/features/auth/presentation/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/auth_repository.dart';

/// Provider for managing authentication state throughout the app
class AuthProvider with ChangeNotifier {
  final AuthRepository _authRepository = AuthRepository();
  User? _user;
  bool _isLoading = false;
  String? _error;
  
  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;
  
  AuthProvider() {
    _initialize();
  }
  
  /// Initialize authentication state
  void _initialize() {
    // Current user
    _user = _authRepository.currentUser;
    
    // Listen for future authentication changes
    _authRepository.authStateChanges.listen((User? user) {
      _user = user;
      _isLoading = false;
      _error = null;
      notifyListeners();
    });
  }
  
  /// Sign in using Google authentication
  Future<void> signInWithGoogle() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      final user = await _authRepository.signInWithGoogle();
      
      if (user == null) {
        _error = 'Login cancelled';
        _isLoading = false;
        notifyListeners();
      }
      
      // Stream will automatically update _user
      
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
  
  /// Sign out from all authentication providers
  Future<void> signOut() async {
    try {
      await _authRepository.signOut();
    } catch (e) {
      rethrow;
    }
  }
  
  /// Clear any authentication error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}