import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_notes/app.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BookmarkNotesApp());
    expect(find.text('Bookmark Notes'), findsOneWidget);
  });
}
