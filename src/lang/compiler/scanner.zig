const std = @import("std");

////////////////////////////////////////

const Scanner = @This();

////////////////////////////////////////

buffer: []const u8,
idx: usize,
line: u32,

////////////////////////////////////////

pub const Token = struct {
    tag: Tag,
    lexem: []const u8,
    line: u32,

    pub const Tag = enum(u8) {
        number_literal,

        //////////////

        lparen,
        rparen,

        semicolon,

        //////////////

        add_operator,
        sub_operator,
        mul_operator,
        div_operator,

        //////////////

        invalid,
        eof,
    };

    pub const of_string = std.StaticStringMap(Tag).initComptime(.{});
};

pub const TokenList = std.MultiArrayList(Token);

////////////////////////////////////////

pub fn init(src: []const u8) Scanner {
    return .{
        .buffer = src,
        .idx = 0,
        .line = 1,
    };
}

pub fn getTokens(s: *Scanner, gpa: std.mem.Allocator) !TokenList {
    var list: TokenList = .empty;
    errdefer list.deinit(gpa);

    while (true) {
        const tok = s.next();
        try list.append(gpa, tok);
        if (tok.tag == .eof) break;
    }

    return list;
}

////////////////////////////////////////

fn peek(s: *const Scanner, dist: usize) ?u8 {
    if (s.idx + dist >= s.buffer.len) return null;
    return s.buffer[s.idx + dist];
}

fn advance(s: *Scanner) ?u8 {
    const char = s.peek(0) orelse return null;
    s.idx += 1;
    return char;
}

fn match(s: *Scanner, char: u8) bool {
    const found = s.peek(0) orelse return false;
    if (found != char) return false;
    _ = s.advance();
    return true;
}

fn token(s: *Scanner, tag: Token.Tag, start: usize) Token {
    return .{
        .tag = tag,
        .lexem = s.buffer[start..s.idx],
        .line = s.line,
    };
}

////////////////////////////////////////

const State = enum(u8) {
    start,

    //////////////

    number,
    number_dot,

    //////////////

    invalid,
};

fn next(s: *Scanner) Token {
    var start = s.idx;

    state: switch (State.start) { // zig fsm
        .start => switch (s.peek(0) orelse return s.token(.eof, start)) {
            '0'...'9' => {
                _ = s.advance();
                continue :state .number;
            },

            ' ', '\t', '\r' => {
                _ = s.advance();
                start = s.idx;
                continue :state .start;
            },

            '\n' => {
                _ = s.advance();
                start = s.idx;
                s.line += 1;
                continue :state .start;
            },

            '(' => {
                _ = s.advance();
                return s.token(.lparen, start);
            },
            ')' => {
                _ = s.advance();
                return s.token(.rparen, start);
            },
            '+' => {
                _ = s.advance();
                return s.token(.add_operator, start);
            },
            '-' => {
                _ = s.advance();
                return s.token(.sub_operator, start);
            },
            '*' => {
                _ = s.advance();
                return s.token(.mul_operator, start);
            },
            '/' => {
                _ = s.advance();
                return s.token(.div_operator, start);
            },
            ';' => {
                _ = s.advance();
                return s.token(.semicolon, start);
            },

            else => {
                _ = s.advance();
                continue :state .invalid;
            },
        },

        .invalid => {
            const char = s.peek(0) orelse return s.token(.invalid, start);
            switch (char) {
                '\n' => {
                    _ = s.advance();
                    s.line += 1;
                    return s.token(.invalid, start);
                },
                else => {
                    _ = s.advance();
                    continue :state .invalid;
                },
            }
        },

        .number => {
            const char = s.peek(0) orelse return s.token(.number_literal, start);
            switch (char) {
                '0'...'9' => {
                    _ = s.advance();
                    continue :state .number;
                },

                '.' => {
                    _ = s.advance();
                    continue :state .number_dot;
                },

                else => return s.token(.number_literal, start),
            }
        },

        .number_dot => {
            const char = s.peek(0) orelse return s.token(.number_literal, start);
            switch (char) {
                '0'...'9' => {
                    _ = s.advance();
                    continue :state .number;
                },

                else => return s.token(.number_literal, start),
            }
        },
    }
}

////////////////////////////////////////
