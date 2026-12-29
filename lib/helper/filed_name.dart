final RegExp _alefs = RegExp('[\u0622\u0623\u0625\u0671]');

/// [name] as a register files it: whichever way an alef is written, and whether a letter is large or small, it is one letter.
String filedName(String name) =>
    name.trim().toLowerCase().replaceAll(_alefs, '\u0627');

/// The letter [name] is filed under, as it is written in the margin: an alef on its own would look like a stroke there.
String letterOf(String name) {
  final filed = filedName(name);
  if (filed.isEmpty) return '';
  final letter = String.fromCharCode(filed.runes.first).toUpperCase();

  return letter == '\u0627' ? '\u0623' : letter;
}
