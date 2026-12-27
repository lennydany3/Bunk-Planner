import 'dart:async';

import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/models/reader_problem.dart';
import 'package:bunk_planner/providers/attendance_provider.dart';
import 'package:bunk_planner/providers/week_editor.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../support/fake_cloud.dart';
import '../support/fake_photos.dart';
import '../utils/timetable_link_test.dart' show designShared;
import 'harness.dart';

/// From the button to the saved week, the way someone does it.
void main() {
  Finder text(String part) => find.textContaining(part).hitTestable();
  void sees(String part) => expect(text(part), findsOneWidget, reason: part);

  Future<AttendanceProvider> open(
    WidgetTester tester, {
    FakeReader? reader,
    FakePhotos? photos,
    FakeAccounts? accounts,
    bool signedIn = true,
    bool empty = true,
    bool introDone = false,
    DateTime Function()? clock,
  }) => startApp(
    tester,
    route: AppRoutes.addTimetable,
    reader: reader ?? FakeReader(),
    photos: photos,
    accounts: accounts,
    signedIn: signedIn,
    empty: empty,
    introDone: introDone,
    clock: clock,
  );

  Future<void> upload(WidgetTester tester) async {
    await tapText(tester, 'Upload timetable photo');
    await tapText(tester, 'Gallery');
    await run(tester, 300);
  }

  Future<void> pickElectives(WidgetTester tester) async {
    sees('OE-1 has 2 options,');
    sees('1 of 2');
    sees('Pick one'); // Nothing is picked for them.
    await tapText(tester, 'Wearable Technology');
    await tapText(tester, 'Continue');
    sees('PE-2 has 3 options,');
    await tapText(tester, 'Artificial Neural Networks');
    await tapText(tester, 'Continue');
    await run(tester, 300);
  }

  testWidgets('from the photo to the subjects', (tester) async {
    final photos = FakePhotos();
    final attendance = await open(tester, photos: photos);
    await upload(tester);
    await pickElectives(tester);
    expect(photos.forgotten, ['/cache/photo.jpg']);

    sees('Found 28 classes,');
    sees('5 need a look.');
    sees('5 left to check');
    sees('Is the first row Monday?');
    await tapText(tester, 'Yes, Monday');
    sees('Thu, 1:15 to 2:00');
    sees('The photo is cut off here. Is this ML?');
    expect(find.text('ML ?'), findsOneWidget);
    await tapText(tester, '4 left to check'); // Not yet.
    expect(attendance.classCount, 0);

    await tapText(tester, 'Change it');
    sees('Thu at 1:15,');
    await tester.ensureVisible(find.text('Machine Learning'));
    await tapText(tester, 'Machine Learning');
    sees('Count CN LAB with CN?');
    await tapText(tester, 'Yes, together');
    sees('Does LIB count for attendance?');
    await tapText(tester, 'Leave it out');
    sees('ML should be 6 hours a week. I found 5.');
    await tapText(tester, 'Change it');
    sees('Tap a class or a free place');
    await tapText(tester, 'That is right');
    sees('Found 27 classes,');
    sees('is it all right?');
    expect(attendance.classCount, 0);

    await tapText(tester, 'Looks right');
    await run(tester, 300);
    expect(attendance.classCount, 27);
    expect(attendance.className, 'III CSE -AIML A');
    expect(
      attendance.subjects.map((s) => s.name),
      containsAll(['Artificial Neural Networks', 'Wearable Technology']),
    );
    sees('What do you take?');
    // The check page is gone, its photo is used up.
    await tester.binding.handlePopRoute();
    await run(tester, 200);
    sees('Add your classes,');
  });

  testWidgets('a QR code from Bunk is not sent anywhere', (tester) async {
    final photos = FakePhotos()..shared = designShared();
    final reader = FakeReader();
    final attendance = await open(tester, photos: photos, reader: reader);
    await upload(tester);
    expect(reader.tokens, isEmpty);
    expect(photos.forgotten, ['/cache/photo.jpg']);
    sees('Found 28 classes,');
    sees('is it all right?');
    expect(attendance.classCount, 0); // Not before someone says so.
    await tapText(tester, 'Looks right');
    await run(tester, 300);
    expect(attendance.classCount, 28);
    expect(attendance.className, 'III CSE-AIML A');
    sees('What do you take?');
  });

  testWidgets('guests sign in and come straight back', (tester) async {
    await open(tester, signedIn: false);
    await tapText(tester, 'Upload timetable photo');
    sees('Sign in to use this,');
    sees("it's free.");
    await tapText(tester, 'Continue with Google');
    sees('Gallery');
    await open(tester, signedIn: false);
    await tapText(tester, 'Upload timetable photo');
    await tapText(tester, 'Type it in instead');
    sees('When do classes run?');
  });

  testWidgets('cancel really cancels', (tester) async {
    final answer = Completer<void>();
    final reader = FakeReader()..wait = answer.future;
    await open(tester, reader: reader);
    await upload(tester);
    sees('Reading your photo,');
    sees("We don't keep it.");
    expect(reader.isCancelled, false);
    await tapText(tester, 'Cancel');
    expect(reader.isCancelled, true);
    answer.complete();
    await run(tester, 200);
    sees('Add your classes,');
  });

  testWidgets('closing the gallery changes nothing', (tester) async {
    await open(tester, photos: FakePhotos()..next = null);
    await upload(tester);
    sees('Add your classes,');
  });

  testWidgets('every problem has its text and its way out', (tester) async {
    for (final (problem, words, button) in [
      (ReaderProblem.noInternet, "No internet, so I can't", 'Try again'),
      (ReaderProblem.dailyLimit, "That's all the photo", 'Type it in'),
      (ReaderProblem.unreadable, "I can't read this one.", 'New photo'),
      (ReaderProblem.notATimetable, "That doesn't look", 'New photo'),
      (ReaderProblem.down, "The reader isn't", 'Try again'),
    ]) {
      final reader = FakeReader()..problems.add(ReaderException(problem));
      await open(tester, reader: reader);
      await upload(tester);
      sees(words);
      sees('Type it in');
      await tapText(tester, button);
      await run(tester, 200);
      sees(switch (button) {
        'Try again' => 'OE-1 has 2 options,',
        'New photo' => 'Add your classes,',
        _ => 'When do classes run?',
      });
    }
    await open(tester, photos: FakePhotos()..isBroken = true);
    await upload(tester);
    sees("I can't read this one.");
  });

  testWidgets('busy counts down', (tester) async {
    final reader = FakeReader()
      ..problems.add(const ReaderException(ReaderProblem.busy, seconds: 3));
    await open(tester, reader: reader);
    await upload(tester);
    sees('Lots of people are reading timetables. Try again in');
    expect(text('Try again now'), findsNothing);
    await run(tester, 3200);
    sees('Try again now.');
    await tapText(tester, 'Try again');
    await run(tester, 200);
    sees('OE-1 has 2 options,');
  });

  testWidgets('an old token is renewed once', (tester) async {
    const refused = ReaderException(ReaderProblem.signIn);
    final reader = FakeReader()..problems.add(refused);
    await open(tester, reader: reader);
    await upload(tester);
    expect(reader.tokens, ['ann', 'ann-new']);
    sees('OE-1 has 2 options,');
    reader.problems.addAll([refused, refused]);
    await open(tester, reader: reader);
    await upload(tester);
    sees('You are signed out.');
  });

  testWidgets('replacing a timetable keeps the attendance', (tester) async {
    var now = designDay;
    final attendance = await open(
      tester,
      empty: false,
      introDone: true,
      clock: () => now,
    );
    attendance.skip(attendance.today.first);
    now = DateTime(2026, 3, 24, 12); // The skipped class is over.
    attendance.refresh();
    final before = {
      for (final s in attendance.subjects) s.name: attendance.resultFor(s).held,
    };
    final classes = attendance.classCount;
    await upload(tester);
    await pickElectives(tester);
    for (final yes in [
      'Yes, Monday', 'Yes, ML', 'Yes, together', 'Yes, it counts', //
    ]) {
      await tapText(tester, yes);
    }
    while (find.text('That is right').evaluate().isNotEmpty) {
      await tapText(tester, 'That is right');
    }
    await tapText(tester, 'Looks right');
    sees('This replaces your weekly classes. Your attendance stays.');
    expect(attendance.classCount, classes);
    await tapText(tester, 'Not yet');
    await tapText(tester, 'Looks right');
    await tapText(tester, 'Replace them');
    await run(tester, 300);
    expect(attendance.classCount, 28);
    for (final s in attendance.subjects) {
      if (before[s.name] case final held?) {
        // ML Lab was at 14:00 today. In the photo it is at 8:50, which is over,
        // so the class of today counts now instead of later.
        final more = s.name == 'ML Lab' ? 1 : 0;
        expect(attendance.resultFor(s).held, held + more, reason: s.name);
      }
    }
    expect(attendance.resultFor(attendance.subjects.first).held, 50);
    expect(attendance.subjects.map((s) => s.name), containsAll(before.keys));
  });

  testWidgets('going back asks, and keeps nothing', (tester) async {
    final attendance = await open(tester);
    await upload(tester);
    await pickElectives(tester);
    final editor = tester.element(find.byType(Navigator)).read<WeekEditor>();
    expect(editor.isCheckingPhoto, true);
    await tapText(tester, '< Back');
    sees('Throw away what I read?');
    await tapText(tester, 'Keep going');
    await tapText(tester, '< Back');
    await tapText(tester, 'Throw away');
    await run(tester, 200);
    sees('Add your classes,');
    expect(editor.isCheckingPhoto, false);
    expect(editor.draft.classes, isEmpty);
    expect(attendance.classCount, 0);
  });

  testWidgets('times can be corrected in between', (tester) async {
    await open(tester);
    await upload(tester);
    await pickElectives(tester);
    await tapText(tester, 'Yes, Monday');
    await tapText(tester, 'Times');
    sees('When do classes run?');
    await tapText(tester, 'Save');
    sees('The photo is cut off here. Is this ML?');
  });
}
