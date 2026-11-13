import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak_calculator_flutter/features/sharing/domain/share_moment.dart';
import 'package:streak_calculator_flutter/features/sharing/presentation/share_card.dart';
import 'package:streak_calculator_flutter/features/sharing/presentation/share_moment_dialog.dart';

Widget _app(ShareMoment moment, {bool celebrate = false, Size? size}) {
  return MediaQuery(
    data: MediaQueryData(size: size ?? const Size(360, 740)),
    child: MaterialApp(
      home: Scaffold(
        body: ShareMomentDialog(moment: moment, celebrate: celebrate),
      ),
    ),
  );
}

void main() {
  testWidgets('celebration: title, card and Share button', (tester) async {
    await tester.pumpWidget(
      _app(ShareMoment.streak(habitTitle: 'Read', days: 7), celebrate: true),
    );

    expect(find.text('Milestone reached!'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('DAY STREAK'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Keep going'), findsOneWidget);
  });

  testWidgets('plain share preview', (tester) async {
    await tester.pumpWidget(
      _app(ShareMoment.streak(habitTitle: 'Read', days: 12)),
    );

    expect(find.text('Share your streak'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('the shared image has opaque corners', (tester) async {
    await tester.pumpWidget(
      _app(ShareMoment.streak(habitTitle: 'Read', days: 7)),
    );

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find
          .ancestor(
            of: find.byType(ShareCard),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return (data!, image.width);
    });
    final (data, width) = bytes!;

    // Alpha of the top-left pixel: chat apps turn transparency black.
    expect(data.getUint8(3), 255);
    // And the top-right one.
    expect(data.getUint8((width - 1) * 4 + 3), 255);
  });

  testWidgets('a very long habit name fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        ShareMoment.streak(
          habitTitle: 'Practise the piano scales and arpeggios for '
              'thirty minutes every single morning before work',
          days: 365,
        ),
        celebrate: true,
        size: const Size(320, 568),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
