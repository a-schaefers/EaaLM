//! Grades, read and averaged.
const std = @import("std");

const GradeError = error{
    Empty,
    OutOfRange,
};

const Letter = enum { a, b, c, f };

/// One student and the marks so far.
const Student = struct {
    name: []const u8,
    marks: []const u8,

    fn average(self: Student) GradeError!u32 {
        if (self.marks.len == 0) return error.Empty;
        var sum: u32 = 0;
        for (self.marks, 0..) |mark, i| {
            if (mark > 100) {
                std.debug.print("mark {d} is {d}\n", .{ i, mark });
                return error.OutOfRange;
            } else {
                sum += mark;
            }
        }
        return sum / @as(u32, @intCast(self.marks.len));
    }
};

fn letter(average: u32) Letter {
    return switch (average) {
        90...100 => .a,
        80...89 => .b,
        70...79 => {
            return .c;
        },
        else => .f,
    };
}

pub fn main() void {
    const students = [_]Student{
        .{ .name = "Ada", .marks = &.{ 96, 88, 100 } },
        .{
            .name = "Grace",
            .marks = &.{ 71, 74 },
        },
    };
    for (students) |student| {
        const average = student.average() catch |err| {
            std.debug.print("{s}: {t}\n", .{ student.name, err });
            continue;
        };
        std.debug.print(
            "{s}: {d} {t}\n",
            .{ student.name, average, letter(average) },
        );
    }
}

test "an empty list has no average" {
    const nobody: Student = .{ .name = "", .marks = &.{} };
    try std.testing.expectError(error.Empty, nobody.average());
}
