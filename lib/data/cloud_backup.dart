import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'ai_gateway.dart';

/// Login and cloud copy of the practice data.
abstract class CloudBackup {
  String? get email;
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> resetPassword(String email);
  Future<void> signOut();
  Future<void> upload(List<Map<String, dynamic>> vivas);
  Future<List<Map<String, dynamic>>> download();

  /// Removes the cloud data and the account.
  Future<void> deleteAccount();
}

/// Firebase Authentication and Firestore. Each user can only reach users/{own id}.
class FirebaseBackup implements CloudBackup {
  static const _timeout = Duration(seconds: 20);

  FirebaseAuth get _auth => FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _vivas =>
      FirebaseFirestore.instance.collection('users').doc(_auth.currentUser!.uid).collection('vivas');

  @override
  String? get email => _auth.currentUser?.email;

  Future<T> _guard<T>(Future<T> Function() work) async {
    try {
      return await work().timeout(_timeout);
    } on FirebaseAuthException catch (e) {
      throw AiError(switch (e.code) {
        'operation-not-allowed' || 'configuration-not-found' => 'Login is not switched on in the Firebase console yet.',
        'email-already-in-use' => 'This email already has an account. Tap Sign in.',
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Wrong email or password.',
        'weak-password' => 'Use a password of at least 6 characters.',
        'invalid-email' => 'This email is not valid.',
        'requires-recent-login' => 'For safety, sign out, sign in again, then delete.',
        _ => e.message ?? e.code,
      });
    } on FirebaseException catch (e) {
      throw AiError(switch (e.code) {
        'permission-denied' => 'The database refused access. Check the Firestore rules.',
        'not-found' => 'The Firestore database is not created yet.',
        _ => e.message ?? e.code,
      });
    } on Exception catch (e) {
      throw AiError('No answer from the cloud. Check your internet and the Firebase setup. ($e)');
    }
  }

  @override
  Future<void> signIn(String email, String password) => _guard(() => _auth.signInWithEmailAndPassword(email: email, password: password));

  @override
  Future<void> signUp(String email, String password) => _guard(() => _auth.createUserWithEmailAndPassword(email: email, password: password));

  @override
  Future<void> resetPassword(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> upload(List<Map<String, dynamic>> vivas) => _guard(() async {
        for (final viva in vivas) {
          await _vivas.doc('${viva['id']}').set({'data': jsonEncode(viva)});
        }
      });

  @override
  Future<List<Map<String, dynamic>>> download() => _guard(() async {
        final snapshot = await _vivas.get(const GetOptions(source: Source.server));
        return [for (final doc in snapshot.docs) jsonDecode(doc.data()['data'] as String) as Map<String, dynamic>];
      });

  @override
  Future<void> deleteAccount() => _guard(() async {
        for (final doc in (await _vivas.get(const GetOptions(source: Source.server))).docs) {
          await doc.reference.delete();
        }
        await _auth.currentUser!.delete();
      });
}
