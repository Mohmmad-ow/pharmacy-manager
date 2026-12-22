import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  testWidgets('the demo banner stays clear of the status bar', (t) async {
    const statusBar = 48.0;
    t.view.padding = const FakeViewPadding(top: statusBar);
    t.view.viewPadding = const FakeViewPadding(top: statusBar);
    await pumpApp(
      t,
      services: testServices(demo: true),
      size: const Size(400, 900),
    );
    final banner = find.byKey(const Key('demo-banner'));
    expect(
      t.getTopLeft(find.byIcon(Icons.science_outlined)).dy,
      greaterThanOrEqualTo(statusBar),
    );
    expect(
      t.getTopLeft(find.byKey(const Key('exit-demo'))).dy,
      greaterThanOrEqualTo(statusBar),
    );
    // The screen below does not leave room for the status bar a second time.
    final bar = t.getRect(find.byType(AppBar).first);
    expect(bar.top, moreOrLessEquals(t.getBottomLeft(banner).dy, epsilon: 1));
    expect(bar.height, kToolbarHeight);
  });
}
