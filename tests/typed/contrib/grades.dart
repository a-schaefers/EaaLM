import 'dart:math';

enum Letter { a, b, f }

/// One student and the marks so far.
class Student {
  final String name;
  final List<int> marks;

  const Student(this.name, {this.marks = const []});

  factory Student.fromJson(Map<String, Object?> json) {
    return Student(
      json['name'] as String,
      marks: [
        for (final mark in json['marks'] as List) mark as int,
        if (json['bonus'] case final int bonus) bonus,
      ],
    );
  }

  int get average {
    if (marks.isEmpty) {
      throw StateError('no marks');
    } else {
      return marks.reduce((a, b) => a + b) ~/ marks.length;
    }
  }

  Letter get letter => switch (average) {
    >= 90 => Letter.a,
    >= 70 => Letter.b,
    _ => Letter.f,
  };
}

Future<void> main() async {
  final students = [
    const Student('Ada', marks: [96, 88, 100]),
    Student.fromJson({
      'name': 'Grace',
      'marks': [71, 74],
    }),
  ];
  for (final student in students) {
    print('${student.name}: ${student.average} ${student.letter.name}');
  }
  students.where((student) => student.average > 70).forEach((student) {
    print(student.name);
  });
  final best = students
      .map((student) => student.average)
      .where((average) => average > 0)
      .reduce(max);
  switch (best) {
    case 100:
      print('perfect');
    default:
      print(best);
  }
}
