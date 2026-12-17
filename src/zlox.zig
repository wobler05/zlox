pub const bytecode = struct {
    pub const Chunk = @import("lang/bytecode/chunk.zig");
};

pub const Value = @import("lang/value.zig").Value;
// pub const Object = @import("lang/object.zig").Object;

pub const VM = @import("lang/vm.zig");

pub const Scanner = @import("lang/compiler/scanner.zig");
