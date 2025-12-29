// lib/features/auth/data/auth_repository.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  AuthRepository({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(
          scopes: ['email', 'profile'],
          signInOption: SignInOption.standard, // ← ✅ CORREGIDO
        );

  // Obtener usuario actual
  User? get currentUser => _firebaseAuth.currentUser;

  // Stream para cambios de autenticación
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Login con Google
  Future<User?> signInWithGoogle() async {
    try {
      print('[AuthRepository] 🔵 Iniciando Google Sign-In...');
      
      // Cerrar sesión previa
      await _googleSignIn.signOut();
      
      // Iniciar con Google (mostrará selector SIEMPRE)
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        print('[AuthRepository] ⚠️ Usuario canceló');
        return null;
      }
      
      print('[AuthRepository] ✅ Google usuario: ${googleUser.email}');
      
      // Obtener tokens
      final GoogleSignInAuthentication googleAuth = 
          await googleUser.authentication;
      
      print('[AuthRepository] 📱 ID Token: ${googleAuth.idToken != null}');
      
      if (googleAuth.idToken == null) {
        throw Exception('No se obtuvo ID Token');
      }
      
      // Crear credencial Firebase
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );
      
      // Autenticar con Firebase
      final UserCredential userCredential = 
          await _firebaseAuth.signInWithCredential(credential);
      
      print('[AuthRepository] 🎉 Firebase auth exitosa: ${userCredential.user?.email}');
      return userCredential.user;
      
    } catch (e) {
      print('[AuthRepository] ❌ Error en signInWithGoogle: $e');
      rethrow;
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
      print('[AuthRepository] 👋 Sesión cerrada');
    } catch (e) {
      print('[AuthRepository] ❌ Error en signOut: $e');
      rethrow;
    }
  }

  // Verificar si está autenticado
  bool get isSignedIn => _firebaseAuth.currentUser != null;
}