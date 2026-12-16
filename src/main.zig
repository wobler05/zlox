const std = @import("std");
const zlox = @import("zlox");

pub fn main(init: std.process.Init) void {
    std.debug.print("Hello, world! ver: {s}", .{zlox.version});
    _ = init;
}
