/// Flutter uses hash routes by default; public sharing URLs use /s/{code}.
/// Honor a visible share path on first load without overriding an explicit hash.
String? shopShareInitialRoute(Uri uri) {
  if (uri.fragment.isNotEmpty && !uri.fragment.startsWith('shop-main-tab/')) {
    return null;
  }
  final parts = uri.pathSegments;
  if (parts.length != 2 ||
      parts.first != 's' ||
      parts[1].trim().isEmpty ||
      parts[1].contains('/')) {
    return null;
  }
  return '/s/${Uri.encodeComponent(parts[1])}';
}
