import 'dart:convert';

import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/photo_reading.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/utils/photo_question.dart';
import 'package:bunk_planner/utils/photo_week.dart';
import 'package:bunk_planner/utils/printed_subjects.dart';
import 'package:bunk_planner/utils/printed_times.dart';
import 'package:bunk_planner/utils/timetable_reader.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sample_reading.dart';

/// A small photo: one list of cells for every row.
PhotoReading photo(
  List<List<(int, int, String)>> rows, {
  List<String?>? days,
  List<(String, String)> periods = const [
    ('9:00', '10:00'), ('10:00', '11:00'), ('11:00', '12:00'), //
  ],
  List<(String, String, String)> subjects = const [],
  Map<String, List<String>> choices = const {},
  List<(String, int, String)> unsure = const [],
}) => PhotoReading(
  periods: periods,
  days: [
    for (final (i, row) in rows.indexed)
      (
        name: days == null ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'][i] : days[i],
        cells: [for (final (f, n, t) in row) (first: f, count: n, text: t)],
      ),
  ],
  subjects: [
    for (final (code, name, hours) in subjects)
      (code: code, name: name, hours: hours),
  ],
  choices: [
    for (final MapEntry(:key, :value) in choices.entries)
      (code: key, options: value),
  ],
  unsure: [for (final (d, p, r) in unsure) (day: d, period: p, reason: r)],
);

extension on PhotoWeek {
  String code(int id, [List<Subject> existing = const []]) =>
      [...existing, ...draft.newSubjects].firstWhere((s) => s.id == id).code;

  /// Each day as text, "-" for free.
  List<String> table([List<Subject> existing = const []]) => [
    for (var day = 1; day <= draft.dayCount; day++)
      [
        for (var row = 0; row < draft.periods.length; row++)
          switch (draft.at(day, row)) {
            null => '-',
            final p when p.first < row => '^',
            final p => code(p.item.subjectId, existing),
          },
      ].join(' '),
  ];

  List<PhotoQuestion> get all => questionsFor(code);
  PhotoQuestion ask(AskAbout about) => all.firstWhere((q) => q.about == about);
  Set<AskAbout> get kinds => {for (final q in all) q.about};
}

void main() {
  group('the sample of the spec', () {
    PhotoWeek read() => readTimetable(sampleReading(), picks: samplePicks);

    test('every cell is where it belongs', () {
      expect(read().table(), [
        'CN DM ML CN ^ LIB',
        'OE ML FLA CN - PE',
        'DM FLA CN CC ML OE',
        'PE IAF FLA OE DM ML',
        'FLA ML CN PE PE DM',
      ]);
      expect(read().draft.periods, const [
        Period(480, 530), Period(530, 580), Period(580, 630), //
        Period(650, 700), Period(700, 750), Period(795, 840),
      ]);
      expect(read().className, 'III CSE -AIML A');
    });

    test('the choices', () {
      final choices = choicesOf(sampleReading());
      expect(
        {for (final c in choices) c.code: c.options.length},
        {'OE-1': 2, 'PE-2': 3},
      );
    });

    test('asks about the days, the cut cell, the lab, LIB and ML', () {
      final week = read();
      expect(
        [for (final q in week.all) q.text],
        [
          'The day names are cut off. Is the first row Monday?',
          'The photo is cut off here. Is this ML?',
          'Count CN LAB with CN?',
          'Does LIB count for attendance?',
          'ML should be 6 hours a week. I found 5.',
        ],
      );
      expect(week.ask(AskAbout.cell).cells, [(weekday: 4, row: 5)]);
    });

    test('ML is never filled in without a question', () {
      final reply = sampleReply()..['unsure'] = <Object>[];
      final week = readTimetable(PhotoReading.fromJson(reply)!);
      final cell = week.ask(AskAbout.cell);
      expect(cell.cells, [(weekday: 4, row: 5)]);
      expect(cell.text, 'It only says "M". Is this ML?');
    });

    test('a yes to everything leaves the classes as they are', () {
      var week = read();
      final before = week.table();
      while (week.all.isNotEmpty) {
        week = week.accept(week.all.first);
      }
      expect(week.table(), before);
    });
  });

  test('times', () {
    int? at(String text) => readClock(text)?.minute;
    for (final (text, minute) in [
      ('8:00', 480), ('8.00', 480), ('08:00', 480), ('8', 480), //
      ('8 am', 480), ('1:15 PM', 795), ('1.15 p.m.', 795), ('13:15', 795),
      ('12:30', 750), ('12 am', 0), ('9 : 40', 580), //
      ('8:75', null), ('25:00', null), ('one', null), ('', null),
    ]) {
      expect(at(text), minute, reason: text);
    }
    List<(int, int, bool)> read(List<(String, String)> printed) => [
      for (final p in readPeriods(printed))
        (p.period.startMinute, p.period.endMinute, p.isPrinted),
    ];
    expect(read([('11:40', '12:30'), ('1:15', '2:00'), ('2', '2:45')]), [
      (700, 750, true), (795, 840, true), (840, 885, true), //
    ]);
    // An afternoon college.
    expect(read([('1:00', '1:50')]), [(780, 830, true)]);
    // Backwards: a likely time, but not as printed.
    expect(read([('9:00', '9:50'), ('9:50', '9:40'), ('10:50', '11:40')]), [
      (540, 590, true), (590, 640, false), (650, 700, true), //
    ]);
    expect(read([('?', '?'), ('9:00', '9:50')]), [
      (480, 530, false), (540, 590, true), //
    ]);
  });

  test('hours', () {
    for (final (text, hours) in [
      ('4', 4), ('3+1', 4), ('4 + 2', 6), ('-', null), ('3-0-2', null), //
      ('', null), ('0', null),
    ]) {
      expect(readHours(text), hours, reason: text);
    }
  });

  group('days', () {
    test('printed days need no question', () {
      final week = readTimetable(
        photo(
          [
            [(1, 1, 'A')],
            [(1, 1, 'B')],
          ],
          days: ['TUESDAY', 'Sat'],
        ),
      );
      expect(week.all, isEmpty);
      expect([for (final c in week.draft.classes) c.weekday], [2, 6]);
    });

    test('"change it" moves every row and its questions on', () {
      var week = readTimetable(sampleReading(), picks: samplePicks);
      final monday = week.table();
      week = week.decline(week.ask(AskAbout.days));
      expect(week.table(), ['- - - - - -', ...monday]);
      expect(week.ask(AskAbout.days).yes, 'Yes, Tuesday');
      expect(week.ask(AskAbout.cell).cells, [(weekday: 5, row: 5)]);
      expect(week.ask(AskAbout.lab).cells, [(weekday: 2, row: 3)]);
      week = week.decline(week.ask(AskAbout.days));
      expect(week.table(), monday);
    });

    test('one missing name, and six rows', () {
      final some = readTimetable(
        photo(
          [
            [(1, 1, 'A')],
            [(1, 1, 'B')],
            [(1, 1, 'C')],
          ],
          days: ['Mon', null, 'Wed'],
        ),
      );
      expect(some.ask(AskAbout.days).yes, 'Yes, Tuesday');
      final six = readTimetable(
        photo(List.filled(6, [(1, 1, 'A')]), days: List.filled(6, 'Day order')),
      );
      expect(six.ask(AskAbout.days).second, SecondButton.none);
      expect(six.draft.dayCount, 6);
    });
  });

  group('labs', () {
    test('keeping it apart makes a subject of its own', () {
      var week = readTimetable(sampleReading(), picks: samplePicks);
      week = week.decline(week.ask(AskAbout.lab));
      expect(week.table().first, 'CN DM ML CNLAB ^ LIB');
      expect(week.draft.newSubjects.last.name, 'CN LAB');
      expect(week.kinds, isNot(contains(AskAbout.lab)));
    });

    test('a lab with its own line is not asked about', () {
      for (final code in ['CN LAB', 'CN']) {
        final week = readTimetable(
          photo(
            [
              [(1, 1, 'CN'), (2, 2, 'CN Lab')],
            ],
            subjects: [
              ('CN', 'Computer Networks', '1'),
              (code, 'Computer Networks Laboratory', '2'),
            ],
          ),
        );
        expect(week.all, isEmpty, reason: code);
        expect(week.table().first, 'CN CNLAB ^');
      }
    });

    test('merged is one class, two equal cells are two', () {
      final week = readTimetable(
        photo([
          [(1, 2, 'A')],
          [(1, 1, 'A'), (2, 1, 'A')],
        ]),
      );
      expect([for (final c in week.draft.classes) c.hours], [2, 1, 1]);
    });
  });

  test('none of these removes the classes, and their doubts', () {
    final week = readTimetable(
      photo(
        [
          [(1, 1, 'PE-1'), (2, 1, 'A')],
        ],
        choices: {
          'PE-1': ['X', 'Y'],
        },
        subjects: [('A', 'Algebra', '1')],
        unsure: [('Mon', 1, 'blurred')],
      ),
      picks: {'PE-1': null},
    );
    expect(week.table().first, '- A -');
    expect(week.all, isEmpty);
    expect([for (final s in week.draft.newSubjects) s.name], ['Algebra']);
  });

  test('the same code twice in the list is a choice as well', () {
    final reading = photo(
      [
        [(1, 1, 'PE')],
      ],
      subjects: [('PE', 'Radar', '3'), ('PE', 'Optics', '3')],
    );
    expect(choicesOf(reading).single.options, ['Radar', 'Optics']);
  });

  test('leaving out LIB takes everything about it away', () {
    var week = readTimetable(sampleReading(), picks: samplePicks);
    week = week.decline(week.ask(AskAbout.counts));
    expect(week.table().first, 'CN DM ML CN ^ -');
    expect(week.draft.newSubjects.any((s) => s.code == 'LIB'), false);
    expect(week.all.any((q) => q.text.contains('LIB')), false);
  });

  test('hours follow from the grid', () {
    var week = readTimetable(
      photo(
        [
          [(1, 1, 'A')],
        ],
        subjects: [('A', 'Algebra', '1+1'), ('B', 'Biology', '1')],
      ),
    );
    expect(
      [for (final q in week.all) q.text],
      [
        'A should be 2 hours a week. I found 1.',
        'B should be 1 hour a week. I found 0.',
      ],
    );
    final ids = {for (final s in week.draft.newSubjects) s.code: s.id};
    week = week.withDraft(week.draft.tap(2, 0, ids['A']!).tap(3, 0, ids['B']!));
    expect(week.all, isEmpty);
  });

  test('nothing is dropped in silence', () {
    final week = readTimetable(
      photo(
        [
          [
            (1, 1, 'A'), (1, 1, 'B'), (3, 2, 'A'), (7, 1, 'B'), (2, 1, 'ZZ'), //
          ],
        ],
        subjects: [('A', 'Algebra', ''), ('B', 'Biology', '')],
        unsure: [('Fri', 1, 'dark'), ('Mon', 9, 'cut off')],
      ),
    );
    expect(week.table().first, 'A ZZ A');
    expect(
      [for (final q in week.all) q.text],
      [
        'It goes on after the last time in the photo. Is this A?',
        'The photo also says B here. Keep A?',
        'ZZ is not in the subject list. Keep it?',
        'B has no time in the photo, so it is not in the grid.',
        'This is hard to read. It has no place in the grid.',
        'The photo is cut off here. It has no place in the grid.',
      ],
    );
    final other = week.decline(week.ask(AskAbout.clash));
    expect(other.table().first, 'B ZZ A');
  });

  test('odd times are asked about until they are changed', () {
    final week = readTimetable(
      photo(
        [
          [(1, 1, 'A')],
        ],
        periods: [('9:00', '9:10'), ('9:30', '9:20'), ('10:30', '11:20')],
      ),
    );
    expect([for (final q in week.all) q.row], [0, 1]);
    final next = week.withDraft(
      week.draft.withPeriods([
        const Period(540, 550),
        const Period(570, 600),
        week.draft.periods.last,
      ]),
    );
    expect([for (final q in next.all) q.row], [0]);
  });

  test('an empty cell that is hard to read', () {
    var week = readTimetable(
      photo(
        [
          [(1, 1, 'A')],
        ],
        unsure: [('1', 2, 'smudge')],
      ),
    );
    expect(week.ask(AskAbout.cell).text, 'This is hard to read. Is this free?');
    final a = week.draft.newSubjects.single.id;
    week = week.withDraft(week.draft.tap(1, 1, a));
    expect(week.all, isEmpty);
  });

  test('subjects that are already there keep their id', () {
    const existing = [
      Subject(id: 4, name: 'Networks', code: 'CN'),
      Subject(id: 5, name: 'machine learning', code: 'MaL'),
      Subject(id: 6, name: 'Radar', code: 'PE'),
    ];
    final week = readTimetable(
      sampleReading(),
      picks: samplePicks,
      existing: existing,
    );
    final rows = week.table(existing);
    expect(rows[0], 'CN DM MaL CN ^ LIB');
    // Last semester's elective is another subject.
    expect(rows[1], 'OE MaL FLA CN - PE2');
    final ids = {for (final c in week.draft.classes) c.subjectId};
    expect(ids, containsAll([4, 5]));
    expect(ids, isNot(contains(6)));
    expect(
      week.draft.newSubjects.map((s) => s.name),
      isNot(contains('Computer Networks')),
    );
  });

  test('a reply that is only partly good', () {
    final reply = jsonDecode(jsonEncode(sampleReply())) as Map<String, Object?>;
    (reply['subjects']! as List).add({'code': 7.5});
    ((reply['days']! as List).first as Map)['cells'] = [
      [1, 1, 'CN'], ['x', 1, 'DM'], null, //
    ];
    reply['unsure'] = 'text';
    final reading = PhotoReading.fromJson(reply)!;
    expect(reading.unusable, greaterThanOrEqualTo(3));
    final week = readTimetable(reading, picks: samplePicks);
    expect(week.table().first, 'CN - - - - -');
    expect(week.ask(AskAbout.leftOut).title, 'The whole table');
    for (final broken in [
      null, 'text', {'kind': 'other'}, {'kind': 'timetable'}, //
      {...reply, 'days': <Object>[]},
    ]) {
      expect(PhotoReading.fromJson(broken), null);
    }
  });
}
