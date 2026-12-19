/// Form validators shared by all screens. Each returns null when valid
/// or a user-facing message, matching Flutter's FormField.validator signature.
/// Rules mirror the API's server-side validation so a record that passes
/// here is never rejected during sync.
class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? requiredText(String? value, {String field = 'This field', int max = 80}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field is required';
    if (v.length > max) return '$field must be $max characters or fewer';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) =>
      (value) => value != original() ? 'Passwords do not match' : null;

  /// Optional money field: empty is allowed, otherwise a non-negative number.
  static String? amount(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final parsed = double.tryParse(v.replaceAll(',', ''));
    if (parsed == null) return 'Enter a number';
    if (parsed < 0) return 'Amount cannot be negative';
    if (parsed > 10000000) return 'Amount is too large';
    return null;
  }

  static String? notes(String? value) =>
      (value ?? '').length > 1000 ? 'Notes must be 1000 characters or fewer' : null;

  static String? url(String? value) {
    final v = value?.trim() ?? '';
    final uri = Uri.tryParse(v);
    if (v.isEmpty || uri == null || !uri.hasScheme || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      return 'Enter a full URL, e.g. http://10.0.2.2:3000/api';
    }
    return null;
  }
}
