String normalizePhoneNumber(String rawNumber) {
  final trimmed = rawNumber.trim();
  if (trimmed.startsWith('+')) {
    return trimmed;
  }
  return '+91$trimmed';
}

bool isValidPhoneNumber(String phoneNumber) {
  return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phoneNumber);
}
