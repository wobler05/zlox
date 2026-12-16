const std = @import("std");
const zlox = @import("../../zlox.zig");

const Value = zlox.Value.Value;

const Chunk = @This();

pub const Instruction = enum(u8) {
    constant,
    constant_extra,

    //////////////

    ret,
};

bytes: std.ArrayListUnmanaged(u8),
constants: std.ArrayListUnmanaged(Value),
lines: std.ArrayListUnmanaged(struct { line: u32, count: u32 }),

////////////////////////////////////////

pub const empty: Chunk = .{
    .bytes = .empty,
    .constants = .empty,
    .lines = .empty,
};

pub fn deinit(chunk: *Chunk, gpa: std.mem.Allocator) void {
    chunk.bytes.deinit(gpa);
    chunk.constants.deinit(gpa);
    chunk.lines.deinit(gpa);

    chunk.* = undefined;
}

pub fn addByte(chunk: *Chunk, gpa: std.mem.Allocator, byte: u8, line: u32) !void {
    try chunk.bytes.append(gpa, byte);

    if (chunk.lines.items.len > 0) {
        var last = &chunk.lines.items[chunk.lines.items.len - 1];
        if (last.line == line) {
            last.count += 1;
            return;
        }
    }

    try chunk.lines.append(gpa, .{ .line = line, .count = 1 });
}

pub fn addInstruction(chunk: *Chunk, gpa: std.mem.Allocator, instruction: Instruction, line: u32) !void {
    try chunk.addByte(gpa, @backingInt(instruction), line);
}

pub fn addConstant(chunk: *Chunk, gpa: std.mem.Allocator, value: Value, line: u32) !void {
    const idx = chunk.constants.items.len;

    if (idx <= 0xFF) {
        try chunk.addInstruction(gpa, .constant, line);
        try chunk.addByte(gpa, @intCast(idx), line);
    } else if (idx <= 0xFF_FF_FF) {
        try chunk.addInstruction(gpa, .constant_extra, line);
        try chunk.addByte(gpa, @intCast(idx >> 16), line);
        try chunk.addByte(gpa, @intCast((idx >> 8) & 0xFF), line);
        try chunk.addByte(gpa, @intCast(idx & 0xFF), line);
    } else {
        return error.TooManyConstants;
    }

    try chunk.constants.append(gpa, value);
}

pub fn getLine(chunk: *Chunk, offset: usize) u32 {
    var remaining = offset;

    for (chunk.lines.items) |lineInfo| {
        if (remaining < lineInfo.count) return lineInfo.line;
        remaining -= lineInfo.count;
    }

    return 0;
}

////////////////////////////////////////

fn constantInstruction(name: []const u8, chunk: *const Chunk, offset: usize, comptime extra: bool) usize {
    var idx: usize = undefined;

    if (!extra) {
        idx = chunk.bytes.items[offset + 1];
    } else {
        const b1 = chunk.bytes.items[offset + 1];
        const b2 = chunk.bytes.items[offset + 2];
        const b3 = chunk.bytes.items[offset + 3];
        idx = (@as(usize, b1) << 16) | (@as(usize, b2) << 8) | b3;
    }

    std.debug.print("{s:<16} {d:>4} '", .{ name, idx });
    zlox.Value.printValue(chunk.constants.items[idx]);
    std.debug.print("'\n", .{});

    return offset + if (extra) 4 else 2;
}

fn debugInstruction(chunk: *Chunk, byte: u8, offset: usize) usize {
    std.debug.print("{d:04} ", .{offset});

    if (offset > 0 and chunk.getLine(offset) == chunk.getLine(offset - 1)) {
        std.debug.print("   | ", .{});
    } else {
        std.debug.print("{d:>4} ", .{chunk.getLine(offset)});
    }

    const instruction: Instruction = @fromBackingInt(byte);

    switch (instruction) {
        .constant => return constantInstruction(@tagName(instruction), chunk, offset, false),
        .constant_extra => return constantInstruction(@tagName(instruction), chunk, offset, true),

        //////////////

        else => {
            std.debug.print("{s:<16}", .{@tagName(instruction)});
            return offset + 1;
        },
    }
}

pub fn debug(chunk: *Chunk, title: []const u8) void {
    std.debug.print("==| {s} |==\n", .{title});

    var offset: usize = 0;
    while (offset < chunk.bytes.items.len) {
        offset = debugInstruction(chunk, chunk.bytes.items[offset], offset);
    }
}

////////////////////////////////////////

test "empty chunk" {
    const chunk: Chunk = .empty;

    try std.testing.expectEqual(@as(usize, 0), chunk.bytes.items.len);
    try std.testing.expectEqual(@as(usize, 0), chunk.constants.items.len);
    try std.testing.expectEqual(@as(usize, 0), chunk.lines.items.len);
}

test "addByte appends and merges lines" {
    const gpa = std.testing.allocator;
    var chunk: Chunk = .empty;
    defer chunk.deinit(gpa);

    try chunk.addByte(gpa, 0x01, 1);
    try chunk.addByte(gpa, 0x02, 1);
    try chunk.addByte(gpa, 0x03, 1);
    try chunk.addByte(gpa, 0x04, 2);

    try std.testing.expectEqualSlices(u8, &.{ 0x01, 0x02, 0x03, 0x04 }, chunk.bytes.items);

    // lines: [{1,3}, {2,1}]
    try std.testing.expectEqual(@as(usize, 2), chunk.lines.items.len);
    try std.testing.expectEqual(@as(u32, 1), chunk.lines.items[0].line);
    try std.testing.expectEqual(@as(u32, 3), chunk.lines.items[0].count);
    try std.testing.expectEqual(@as(u32, 2), chunk.lines.items[1].line);
    try std.testing.expectEqual(@as(u32, 1), chunk.lines.items[1].count);
}

test "addInstruction writes opcode byte" {
    const gpa = std.testing.allocator;
    var chunk: Chunk = .empty;
    defer chunk.deinit(gpa);

    try chunk.addInstruction(gpa, .ret, 1);
    try chunk.addInstruction(gpa, .constant, 2);

    try std.testing.expectEqual(@as(usize, 2), chunk.bytes.items.len);
    try std.testing.expectEqual(@backingInt(Instruction.ret), chunk.bytes.items[0]);
    try std.testing.expectEqual(@backingInt(Instruction.constant), chunk.bytes.items[1]);
}

test "addConstant small index" {
    const gpa = std.testing.allocator;
    var chunk: Chunk = .empty;
    defer chunk.deinit(gpa);

    try chunk.addConstant(gpa, 42, 1);

    try std.testing.expectEqual(@as(usize, 2), chunk.bytes.items.len);
    try std.testing.expectEqual(@backingInt(Instruction.constant), chunk.bytes.items[0]);
    try std.testing.expectEqual(@as(u8, 0), chunk.bytes.items[1]);
    try std.testing.expectEqual(@as(usize, 1), chunk.constants.items.len);
}

test "addConstant extra index" {
    const gpa = std.testing.allocator;
    var chunk: Chunk = .empty;
    defer chunk.deinit(gpa);

    // 256 констант → следующая получит индекс 256 (0x000100)
    for (0..256) |i| {
        try chunk.constants.append(gpa, @floatFromInt(i));
    }

    try chunk.addConstant(gpa, 256, 1);

    try std.testing.expectEqual(@as(usize, 4), chunk.bytes.items.len);
    try std.testing.expectEqual(@backingInt(Instruction.constant_extra), chunk.bytes.items[0]);
    try std.testing.expectEqual(@as(u8, 0x00), chunk.bytes.items[1]);
    try std.testing.expectEqual(@as(u8, 0x01), chunk.bytes.items[2]);
    try std.testing.expectEqual(@as(u8, 0x00), chunk.bytes.items[3]);
    try std.testing.expectEqual(@as(usize, 257), chunk.constants.items.len);
}
