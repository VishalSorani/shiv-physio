// Renders each exercise demo to PNG files for a visual check.
// Not part of the normal run: needs DEMO_OUT=<folder>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shiv_physio_app/pose_coach/coach_exercise.dart';
import 'package:shiv_physio_app/pose_coach/exercise_demo.dart';

void main() {
  final out = Platform.environment['DEMO_OUT'];
  testWidgets('render demos', (tester) async {
    for (final e in CoachExercise.all) {
      final demo = ExerciseDemo.of(e.id);
      expect(demo, isNotNull, reason: e.id);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: Container(
                width: 300,
                height: 220,
                color: Colors.white,
                child: ExerciseDemoView(demo: demo!),
              ),
            ),
          ),
        ),
      );
      // Rest, half way up, top
      for (final (i, ms) in [(0, 300), (1, 1220), (2, 2200)].indexed) {
        await tester.pump(Duration(milliseconds: i == 0 ? ms.$2 : ms.$2 - [300, 1220, 2200][i - 1]));
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$out/${e.id}_$i.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
    }
  }, skip: out == null);
}
