const std = @import("std");
const zlox = @import("zlox");

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();

    const code =
        \\  1123 + 3.4;
    ;

    var scanner: zlox.Scanner = .init(code);
    const tokens = try scanner.getTokens(gpa);

    for (tokens.items(.tag), tokens.items(.lexem)) |tag, lex| {
        std.debug.print("{s} '{s}'\n", .{ @tagName(tag), lex });
    }
}
