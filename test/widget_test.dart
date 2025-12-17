// This is a basic Flutter widget test.

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/main.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() {
  testWidgets('Renders the main screen with a title and search bar',
      (WidgetTester tester) async {
    // Create an instance of YoutubeExplode for the test.
    final yt = YoutubeExplode();

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(yt: yt));

    // pump() will ensure that the widget tree is fully built and rendered.
    await tester.pump();

    // Verify that the navigation bar title is rendered.
    expect(find.text('YouTube Music'), findsOneWidget);

    // Verify that the search text field is present.
    expect(find.byType(CupertinoSearchTextField), findsOneWidget);
  });
}
