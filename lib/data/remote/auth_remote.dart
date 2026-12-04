import 'package:firebase_auth/firebase_auth.dart';

/// Sesión anónima de Firebase Auth: cada teléfono es un explorador sin
/// cuenta ni contraseña.
class AuthRemote {
  AuthRemote(this._auth);

  final FirebaseAuth _auth;

  String? get uid => _auth.currentUser?.uid;

  /// Devuelve el `uid`, iniciando sesión anónima si hace falta (la primera
  /// vez necesita internet; luego la sesión queda guardada en el teléfono).
  Future<String> ensureSignedIn() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    final cred = await _auth.signInAnonymously().timeout(
      const Duration(seconds: 20),
    );
    return cred.user!.uid;
  }

  /// Cierra la sesión y abre una nueva identidad anónima ("Reiniciar
  /// aventura").
  Future<String> renew() async {
    await _auth.signOut();
    return ensureSignedIn();
  }
}
