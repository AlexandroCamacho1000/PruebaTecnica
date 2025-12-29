// lib/features/auth/data/auth_repository.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Repository for authentication operations
class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  AuthRepository({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(
          scopes: ['email', 'profile'],
          signInOption: SignInOption.standard,
        );

  /// Get current authenticated user
  User? get currentUser => _firebaseAuth.currentUser;

  /// Stream for authentication state changes
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  /// Sign in with Google authentication
  Future<User?> signInWithGoogle() async {
    try {
      // Sign out any previous session
      await _googleSignIn.signOut();
      
      // Start Google Sign-In (will always show account selector)
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        return null; // User cancelled
      }
      
      // Get authentication tokens
      final GoogleSignInAuthentication googleAuth = 
          await googleUser.authentication;
      
      if (googleAuth.idToken == null) {
        throw Exception('No ID token received');
      }
      
      // Create Firebase credential
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );
      
      // Authenticate with Firebase
      final UserCredential userCredential = 
          await _firebaseAuth.signInWithCredential(credential);
      
      return userCredential.user;
      
    } catch (e) {
      rethrow;
    }
  }

  /// Sign out from all authentication providers
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
    } catch (e) {
      rethrow;
    }
  }

  /// Check if user is currently signed in
  bool get isSignedIn => _firebaseAuth.currentUser != null;
}