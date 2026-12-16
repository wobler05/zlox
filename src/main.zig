const std = @import("std");
const zlox = @import("zlox");

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();

    var chunk: zlox.bytecode.Chunk = .empty;
    defer chunk.deinit(gpa);

    for (1..6) |i| try chunk.addConstant(gpa, .fromNumber(@floatFromInt(i)), 1);
    try chunk.addInstruction(gpa, .ret, 2);

    chunk.debug("test");

    var vm: zlox.VM = .init();
    try vm.interpret(gpa, &chunk);
}
