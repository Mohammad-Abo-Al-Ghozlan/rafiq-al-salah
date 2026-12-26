enum ContactField { name, email, message }

class ContactMessage {
  const ContactMessage({
    required this.id,
    required this.name,
    required this.email,
    required this.message,
    required this.createdAt,
  });

  /// Sent as `clientMessageId`, so that a retry never creates a duplicate.
  final String id;
  final String name;
  final String email;
  final String message;
  final DateTime createdAt;
}

/// The same limits as the server's `StoreContactRequest`.
abstract final class ContactRules {
  static const int minName = 2;
  static const int maxName = 80;
  static const int maxEmail = 254;
  static const int minMessage = 10;
  static const int maxMessage = 2000;

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? name(String? value) {
    final length = (value ?? '').trim().runes.length;
    if (length < minName) return 'اكتب اسمك';
    if (length > maxName) return 'الاسم طويل جدًا';
    return null;
  }

  static String? email(String? value) {
    final email = (value ?? '').trim();
    if (email.length > maxEmail || !_email.hasMatch(email)) {
      return 'اكتب بريدًا إلكترونيًا صحيحًا';
    }
    return null;
  }

  static String? message(String? value) {
    final length = (value ?? '').trim().runes.length;
    if (length < minMessage) return 'اكتب $minMessage أحرف على الأقل';
    if (length > maxMessage) return 'الحد الأقصى $maxMessage حرف';
    return null;
  }
}
