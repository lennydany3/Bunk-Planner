import 'package:bunk_planner/config/app_constants.dart';
import 'package:bunk_planner/config/app_routes.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_links.dart';
import 'harness.dart';

void main() {
  final line = find.textContaining('By continuing', findRichText: true);

  Rect boxOf(WidgetTester tester, String words) {
    final text = tester.renderObject<RenderParagraph>(line);
    final start = text.text.toPlainText().indexOf(words);
    final box = text
        .getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + words.length),
        )
        .first
        .toRect();
    return box.shift(text.localToGlobal(Offset.zero));
  }

  testWidgets('the links open the pages, also with a touch next to them', (
    tester,
  ) async {
    final links = FakeLinks();
    await startApp(tester, route: AppRoutes.login, links: links);
    final terms = boxOf(tester, 'Terms');
    final privacy = boxOf(tester, 'Privacy');
    await tester.tapAt(terms.center);
    await tester.tapAt(privacy.center);
    await tester.tapAt(terms.topCenter - const Offset(0, 9));
    await run(tester, 100);
    expect(links.opened, [
      AppConstants.termsUrl,
      AppConstants.privacyUrl,
      AppConstants.termsUrl,
    ]);
    // Words away from both are no link.
    await tester.tapAt(boxOf(tester, 'never').center);
    await run(tester, 100);
    expect(links.opened, hasLength(3));
  });

  testWidgets('without a browser the address is shown', (tester) async {
    await startApp(
      tester,
      route: AppRoutes.login,
      links: FakeLinks()..works = false,
    );
    await tester.tapAt(boxOf(tester, 'Terms').center);
    await run(tester, 100);
    expect(find.textContaining(AppConstants.termsUrl), findsOneWidget);
  });
}
