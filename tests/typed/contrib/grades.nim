## Grades, read and averaged.
import std/[strformat, strutils, tables]

const
  MaxMark = 100
  Usage = """
usage: grades
prints each average
"""

type
  GradeError = object of ValueError
  Letter = enum
    a, b, c, f
  Student = ref object
    name: string
    marks: seq[int]

proc average(student: Student): int =
  ## The mean of the marks so far.
  if student.marks.len == 0:
    raise newException(GradeError, "no marks")
  for i, mark in student.marks:
    if mark > MaxMark:
      echo &"mark {i} is {mark}"
      continue
    elif mark < 0:
      return 0
    else:
      result += mark
  result = result div student.marks.len

proc letter(average: int): Letter =
  case average
  of 90..100: a
  of 80..89: b
  of 70..79:
    c
  else: f

iterator passed(students: seq[Student]): Student =
  for student in students:
    if student.average >= 70:
      yield student

when isMainModule:
  let students = @[
    Student(name: "Ada", marks: @[96, 88, 100]),
    Student(name: "Grace", marks: @[71, 74]),
  ]
  var seen = initTable[string, Letter]()
  echo Usage.strip
  for student in students.passed:
    try:
      let average = student.average
      seen[student.name] = average.letter
      echo &"{student.name}: {average}"
    except GradeError as error:
      echo error.msg
    finally:
      discard
  doAssert seen.len == 2
