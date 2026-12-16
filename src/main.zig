const std = @import("std");
const zlox = @import("zlox");

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();

    var chunk: zlox.bytecode.Chunk = .empty;
    defer chunk.deinit(gpa);

    try chunk.addConstant(gpa, 42, 1);
    try chunk.addInstruction(gpa, .ret, 1);

    chunk.debug("test");
}
