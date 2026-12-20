import 'package:flutter_test/flutter_test.dart';

import 'package:p011/services/text_fixes.dart';

void main() {
  test('adds a space between sentences that were joined', () {
    expect(
      fixSentenceSpacing("Want to go with you?What's up?"),
      "Want to go with you? What's up?",
    );
    expect(fixSentenceSpacing('Hello.World'), 'Hello. World');
  });

  test('leaves normal text alone', () {
    expect(fixSentenceSpacing('Hello. How are you?'), 'Hello. How are you?');
    expect(fixSentenceSpacing('Version 3.5 is out'), 'Version 3.5 is out');
    expect(fixSentenceSpacing('Node.JS and example.com'), 'Node.JS and example.com');
  });
}