import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:easy_localization/easy_localization.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Mevcut kullanıcıyı dinlemek için stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  
  // Mevcut kullanıcı
  User? get currentUser => _auth.currentUser;

  /// Kayıt Olma Metodu
  Future<UserCredential?> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required String nickname,
  }) async {
    try {
      // 1. Firebase Auth ile kullanıcı oluştur
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) throw Exception('user_creation_failed'.tr());

      // 2. Kullanıcının adını güncelle
      await user.updateDisplayName(nickname);
      
      // 3. Firestore'a kullanıcı bilgilerini kaydet
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': email,
        'name': name,
        'nickname': nickname,
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      return userCredential;
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth Error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Genel Hata: $e');
      rethrow;
    }
  }

  /// Giriş Yapma Metodu
  Future<UserCredential?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential;
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth Error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Genel Hata: $e');
      rethrow;
    }
  }

  /// Çıkış Yapma Metodu
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Şifre Sıfırlama E-postası Gönderme
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth Error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Genel Hata: $e');
      rethrow;
    }
  }
}
