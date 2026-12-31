class InputValidator {
  static final RegExp _htmlTagRegex = RegExp(r'<[^>]*>');
  static final RegExp _controlCharsRegex = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

  /// Removes control characters and HTML/script tags to prevent injection.
  static String sanitize(String input) {
    return input
        .replaceAll(_controlCharsRegex, '')
        .replaceAll(_htmlTagRegex, '')
        .trim();
  }

  static String? validateTitle(String? value) {
    final clean = sanitize(value ?? '');
    if (clean.isEmpty) return 'Title is required';
    if (clean.length < 3) return 'Title must be at least 3 characters';
    if (clean.length > 120) return 'Title must be 120 characters or fewer';
    return null;
  }

  static String? validateDescription(String? value) {
    final clean = sanitize(value ?? '');
    if (clean.isEmpty) return 'Description is required';
    if (clean.length < 10) return 'Description must be at least 10 characters';
    if (clean.length > 2000) {
      return 'Description must be 2000 characters or fewer';
    }
    return null;
  }

  static String? validateComment(String? value) {
    final clean = sanitize(value ?? '');
    if (clean.isEmpty) return 'Comment cannot be empty';
    if (clean.length < 2) return 'Comment must be at least 2 characters';
    if (clean.length > 500) return 'Comment must be 500 characters or fewer';
    return null;
  }

  static List<String> sanitizeTags(String rawTags) {
    return rawTags
        .split(',')
        .map(sanitize)
        .where((t) => t.isNotEmpty)
        .take(8)
        .toList();
  }
}
