// lib/features/auth/presentation/pages/login_page.dart
import 'package:flutter/material.dart';
import '../../data/auth_repository.dart';  // ✅ Solo esto

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isLoading = false;
  String? _error;
  final AuthRepository _authRepository = AuthRepository();  // ✅ Directo

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                const Icon(
                  Icons.article,
                  size: 80,
                  color: Colors.blue,
                ),
                const SizedBox(height: 20),
                
                // Título
                const Text(
                  'Daily News',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                
                const Text(
                  'Lee, crea y comparte artículos con la comunidad',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 50),
                
                // Botón Google
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () async {
                            setState(() {
                              _isLoading = true;
                              _error = null;
                            });
                            
                            try {
                              print('🔐 Iniciando login directo...');
                              final user = await _authRepository.signInWithGoogle();
                              
                              if (user != null) {
                                print('✅ Login exitoso: ${user.email}');
                                // ✅ Navegación DIRECTA
                                Navigator.pushReplacementNamed(context, '/home');
                              } else {
                                print('⚠️ Login cancelado');
                                setState(() {
                                  _error = 'Login cancelado';
                                });
                              }
                            } catch (e) {
                              print('❌ Error: $e');
                              setState(() {
                                _error = e.toString();
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: ${e.toString()}'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            } finally {
                              setState(() {
                                _isLoading = false;
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: Colors.grey),
                      ),
                      elevation: 1,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.g_mobiledata, size: 24),
                              SizedBox(width: 12),
                              Text(
                                'Continuar con Google',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Mostrar estado
                if (_isLoading)
                  const Text(
                    'Iniciando sesión...',
                    style: TextStyle(color: Colors.blue),
                  ),
                
                if (_error != null)
                  Text(
                    'Error: $_error',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                
                const SizedBox(height: 20),
                
                // Términos
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    'Al continuar, aceptas nuestros Términos de Servicio y Política de Privacidad',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}