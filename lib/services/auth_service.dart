import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_storage/get_storage.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _box = GetStorage();

  static const rememberMeKey = "REMEMBER_ME";
  static const savedEmailKey = "SAVED_EMAIL";
  static const savedPasswordKey = "SAVED_PASSWORD";

  // ── Firebase Auth ──

  Future<UserCredential> registerWithEmail(
    String email,
    String password,
  ) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> loginWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> logout() async {
    await _auth.signOut();
    //Get.deleteAll();
  }

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ── Persistence (GetStorage) ───

  bool isRemembered() => _box.read(rememberMeKey) ?? false;

  Future<void> saveRememberMe(bool value) async {
    await _box.write(rememberMeKey, value);
  }

  String? getSavedEmail() => _box.read(savedEmailKey);

  Future<void> saveEmail(String email) async {
    await _box.write(savedEmailKey, email);
  }

  String? getSavedPassword() => _box.read(savedPasswordKey);

  Future<void> savePassword(String password) async {
    await _box.write(savedPasswordKey, password);
  }

  Future<void> clearSavedCredentials() async {
    await _box.remove(savedEmailKey);
    await _box.remove(savedPasswordKey);
  }
}
