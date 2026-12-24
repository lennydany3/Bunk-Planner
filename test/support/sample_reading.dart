import 'package:bunk_planner/models/photo_reading.dart';

/// What the sample photo of the spec says, in the format of the reader.
Map<String, Object?> sampleReply() => {
  'kind': 'timetable',
  'class_name': 'III CSE -AIML A',
  'periods': [
    ['8.00', '8:50'], ['8:50', '9:40'], ['9:40', '10:30'], //
    ['10:50', '11:40'], ['11:40', '12:30'], ['1:15', '2:00'],
  ],
  'days': [
    {
      'day': null,
      'cells': [
        [1, 1, 'CN'], [2, 1, 'DM'], [3, 1, 'ML'], [4, 2, 'CN LAB'], //
        [6, 1, 'LIB'],
      ],
    },
    {
      'day': null,
      'cells': [
        [1, 1, 'OE-1'], [2, 1, 'ML'], [3, 1, 'FLA'], [4, 1, 'CN'], //
        [6, 1, 'PE-2'],
      ],
    },
    {
      'day': null,
      'cells': [
        [1, 1, 'DM'], [2, 1, 'FLA'], [3, 1, 'CN'], [4, 1, 'CC'], //
        [5, 1, 'ML'], [6, 1, 'OE-1'],
      ],
    },
    {
      'day': null,
      'cells': [
        [1, 1, 'PE-2'], [2, 1, 'IAF'], [3, 1, 'FLA'], [4, 1, 'OE-1'], //
        [5, 1, 'DM'], [6, 1, 'M'],
      ],
    },
    {
      'day': null,
      'cells': [
        [1, 1, 'FLA'], [2, 1, 'ML'], [3, 1, 'CN'], [4, 1, 'PE-2'], //
        [5, 1, 'PE-2'], [6, 1, 'DM'],
      ],
    },
  ],
  'subjects': [
    {'code': 'DM', 'name': 'Discrete Mathematics', 'hours': '3+1'},
    {'code': 'FLA', 'name': 'Formal Language and Automata', 'hours': '4'},
    {'code': 'CN', 'name': 'Computer Networks', 'hours': '4+2'},
    {'code': 'ML', 'name': 'Machine Learning', 'hours': '4+2'},
    {'code': 'IAF', 'name': 'Indian Art Form', 'hours': '1'},
    {'code': 'CC', 'name': 'Community Connect', 'hours': '1'},
    {'code': 'LIB', 'name': 'Library', 'hours': '1'},
  ],
  'choices': [
    {
      'code': 'PE-2',
      'options': [
        'Artificial Neural Networks',
        'Information Retrieval',
        'ERP Solution for Digital Enterprises',
      ],
    },
    {
      'code': 'OE-1',
      'options': ['Wearable Technology', 'Introduction to Robotics'],
    },
  ],
  'unsure': [
    [4, 6, 'cut off'],
  ],
};

PhotoReading sampleReading() => PhotoReading.fromJson(sampleReply())!;

const samplePicks = {
  'PE-2': 'Artificial Neural Networks',
  'OE-1': 'Wearable Technology',
};
