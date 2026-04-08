String mediaDisplayName(String path) {
  final uri = Uri.tryParse(path);
  if (uri != null && uri.pathSegments.isNotEmpty) {
    final last = uri.pathSegments.last;
    if (last.isNotEmpty) {
      return last;
    }
  }

  final parts = path.split(RegExp(r'[\\/]'));
  if (parts.isEmpty) {
    return path;
  }
  return parts.last;
}
