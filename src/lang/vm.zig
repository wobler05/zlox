const std = @import("std");
const zlox = @import("../zlox.zig");

////////////////////////////////////////

const Chunk = zlox.bytecode.Chunk;
const Value = zlox.Value;

////////////////////////////////////////

const VM = @This();

////////////////////////////////////////

chunk: *const Chunk,
ip: usize,
stack: std.ArrayListUnmanaged(Value),

////////////////////////////////////////

pub fn init() VM {
    return .{
        .chunk = undefined,
        .ip = 0,
        .stack = .empty,
    };
}

pub fn deinit(vm: *VM, gpa: std.mem.Allocator) void {
    vm.stack.deinit(gpa);
}

pub fn interpret(vm: *VM, gpa: std.mem.Allocator, chunk: *const Chunk) !void {
    vm.chunk = chunk;
    vm.ip = 0;

    try vm.run(gpa);
}

////////////////////////////////////////

fn readByte(vm: *VM) u8 {
    const byte = vm.chunk.bytes.items[vm.ip];
    vm.ip += 1;
    return byte;
}

fn read24Bit(vm: *VM) usize {
    const b1 = vm.readByte();
    const b2 = vm.readByte();
    const b3 = vm.readByte();
    return (@as(usize, b1) << 16) | (@as(usize, b2) << 8) | b3;
}

fn run(vm: *VM, gpa: std.mem.Allocator) !void {
    while (true) {
        const instruction: Chunk.Instruction = @fromBackingInt(vm.readByte());
        switch (instruction) {
            .constant => {
                const idx: usize = vm.readByte();
                try vm.stack.append(gpa, vm.chunk.constants.items[idx]);
            },
            .constant_extra => {
                const idx: usize = vm.read24Bit();
                try vm.stack.append(gpa, vm.chunk.constants.items[idx]);
            },

            //////////////

            .ret => {
                const value = vm.stack.pop() orelse {
                    std.debug.print("stack underflow\n", .{});
                    return;
                };

                value.print();
                std.debug.print("\n", .{});
                return;
            },
        }
    }
}

////////////////////////////////////////
