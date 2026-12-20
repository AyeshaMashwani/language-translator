/// The free translate endpoint sometimes joins sentences without a space
/// ("Want to go with you?What's up?"). This adds the missing space.
String fixSentenceSpacing(String text) {
  return text.replaceAllMapped(
    RegExp(r'(\p{Ll}[.!?])(\p{Lu}\p{Ll})', unicode: true),
    (m) => '${m[1]} ${m[2]}',
  );
}