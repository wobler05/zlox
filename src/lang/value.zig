const std = @import("std");

pub const Value = union(enum) {
    number: f64,
    // boolean: bool,
    // string: []const u8,
    // nil,

    pub fn fromNumber(num: f64) Value {
        return .{ .number = num };
    }

    pub fn print(value: Value) void {
        switch (value) {
            .number => |num| std.debug.print("{d}", .{num}),
        }
    }
};
