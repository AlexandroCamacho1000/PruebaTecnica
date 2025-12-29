// lib/features/auth/presentation/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/auth_repository.dart';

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
  
  void _initialize() {
    // Usuario actual
    _user = _authRepository.currentUser;
    print('[AuthProvider] Usuario inicial: ${_user?.email ?? "null"}');
    
    // Escuchar cambios futuros
    _authRepository.authStateChanges.listen((User? user) {
      print('[AuthProvider] Cambio detectado: ${user?.email ?? "null"}');
      _user = user;
      _isLoading = false;
      _error = null;
      notifyListeners();
      
      // Si hay usuario, podrías navegar automáticamente aquí
      if (user != null) {
        print('[AuthProvider] Login exitoso, navegar a home...');
        // La navegación se manejará en main.dart o aquí
      }
    });
  }
  
  Future<void> signInWithGoogle() async {
    try {
      print('[AuthProvider] 🔵 Iniciando login con Google...');
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      final user = await _authRepository.signInWithGoogle();
      
      if (user == null) {
        print('[AuthProvider] ⚠️ Login cancelado por usuario');
        _error = 'Login cancelado';
        _isLoading = false;
        notifyListeners();
      }
      
      // El stream se encargará de actualizar _user automáticamente
      
    } catch (e) {
      print('[AuthProvider] ❌ Error: $e');
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
  
  Future<void> signOut() async {
    try {
      await _authRepository.signOut();
    } catch (e) {
      print('[AuthProvider] ❌ Error en logout: $e');
      rethrow;
    }
  }
  
  void clearError() {
    _error = null;
    notifyListeners();
  }
}