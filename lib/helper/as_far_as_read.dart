/// The parts of a list once more, from the first to the one that was read last. Null where one of them did not come: what the customer has
/// read stands until all of it is there again, and they stay at the place they had come to.
Future<List<T>?> asFarAsRead<T extends Object>(
    int last, Future<T?> Function(int offset) ask) async {
  final List<T> parts = <T>[];
  for (int offset = 1; offset <= last; offset++) {
    final T? part = await ask(offset);
    if (part == null) return null;
    parts.add(part);
  }

  return parts;
}
