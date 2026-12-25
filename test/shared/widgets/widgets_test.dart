import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';
import 'package:spendwise/shared/widgets/loading_view.dart';
import 'package:spendwise/shared/widgets/message_view.dart';

import '../../support/fonts.dart';
import '../../support/show.dart';

void main() {
  setUpAll(loadFonts);

  group('MessageView', () {
    testWidgets('W8: says what is the matter and offers one action', (
      tester,
    ) async {
      var taps = 0;
      await tester.show(
        MessageView(
          title: 'Title',
          text: 'Explanation',
          action: 'Do it',
          onAction: () => taps++,
        ),
      );
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Explanation'), findsOneWidget);
      await tester.tap(find.text('Do it'));
      expect(taps, 1);
    });

    testWidgets('W9: every part can be reached with 200% text on a small '
        'phone held sideways', (tester) async {
      tester.useScreen(480, 320, textScale: 2);
      await tester.show(
        MessageView(
          title: 'A title that needs more than one line',
          text: 'An explanation that is long enough to fill the screen. ' * 3,
          action: 'Do it',
          onAction: () {},
        ),
      );
      await tester.ensureVisible(find.text('Do it'));
      await tester.pumpAndSettle();
      expect(find.text('Do it').hitTestable(), findsOneWidget);
    });
  });

  group('LoadingView', () {
    testWidgets('W8: waits a moment, so a fast page does not flicker', (
      tester,
    ) async {
      await tester.show(const LoadingView());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pump(const Duration(milliseconds: 299));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    });

    testWidgets('leaves nothing behind when the page is ready earlier', (
      tester,
    ) async {
      await tester.show(const LoadingView());
      await tester.show(const Text('ready'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('ready'), findsOneWidget);
    });
  });

  group('AmountText', () {
    Color? colorOf(WidgetTester tester) => tester
        .renderObject<RenderParagraph>(find.byType(RichText))
        .text
        .style
        ?.color;

    testWidgets('W9: income has a colour, and spending has a minus', (
      tester,
    ) async {
      await tester.show(const AmountText(Money(6850000), isIncome: true));
      expect(find.text('₹68,500.00'), findsOneWidget);
      final income = colorOf(tester);
      await tester.show(const AmountText(Money(-25000)));
      expect(find.text('−₹250.00'), findsOneWidget);
      expect(colorOf(tester), isNot(income));
    });

    testWidgets('amounts of equal length line up', (tester) async {
      await tester.show(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AmountText(Money(11111111), key: Key('narrow digits')),
            AmountText(Money(80888888), key: Key('wide digits')),
          ],
        ),
      );
      final narrow = tester.getSize(find.byKey(const Key('narrow digits')));
      final wide = tester.getSize(find.byKey(const Key('wide digits')));
      expect(narrow.width, moreOrLessEquals(wide.width, epsilon: 0.1));
    });

    testWidgets('W10: the largest total fits on the narrowest phone with '
        '200% text', (tester) async {
      tester.useScreen(320, 640, textScale: 2);
      await tester.show(
        const Padding(
          padding: EdgeInsets.all(20),
          child: AmountText(Money.max, isTotal: true),
        ),
      );
      final text = tester.getRect(find.byType(RichText));
      expect(text.left, greaterThanOrEqualTo(20));
      expect(text.right, lessThanOrEqualTo(300));
    });
  });

  group('askBefore', () {
    Future<List<bool>> open(WidgetTester tester) async {
      final answers = <bool>[];
      await tester.show(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => answers.add(
              await askBefore(
                context,
                title: 'Delete the account "Bank"?',
                text: 'This cannot be undone.',
                action: 'Delete account',
              ),
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return answers;
    }

    testWidgets('W7: only a tap on the action means yes', (tester) async {
      final answers = await open(tester);
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(answers, [true]);
    });

    testWidgets('W7: "Cancel" means no', (tester) async {
      final answers = await open(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(answers, [false]);
    });

    testWidgets('W7: a tap beside the question means no', (tester) async {
      final answers = await open(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(answers, [false]);
    });

    testWidgets('W7: the back button means no', (tester) async {
      final answers = await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(answers, [false]);
    });
  });

  test('the two themes are light and dark', () {
    expect(lightTheme.brightness, Brightness.light);
    expect(darkTheme.brightness, Brightness.dark);
  });
}
