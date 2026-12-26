/// Pure domain representation of the currently authenticated user session.
final class AuthSession {
  const AuthSession({required this.uid, required this.isAdmin});

  final String uid;
  final bool isAdmin;
}
