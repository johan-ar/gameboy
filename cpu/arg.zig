const std = @import("std");
const ComptimeEnumMap = @import("../comptime_enum_map.zig").ComptimeEnumMap;

/// Condition Code
pub const CC = enum(u2) { C, NC, Z, NZ };

pub const Flag = enum(u3) { c, h, n, z };

pub const Reg8 = enum { A, F, B, C, D, E, H, L };

pub const Reg16 = enum { AF, BC, DE, HL, SP, PC };

pub const Args = struct {
    Arg,
    Arg,
};

pub const ArgTag = std.meta.Tag(Arg);

pub const Arg = union(enum) {
    _: void,
    r8: Reg8,
    @"[r8]": Reg8,
    r16: Reg16,
    @"[r16]": Reg16,
    @"[hl+]": Reg16,
    @"[hl-]": Reg16,
    n8: u8,
    @"[n8]": u8,
    n16: u16,
    @"[n16]": u16,
    @"sp+e8": i8,
    e8: i8,
    u3: u3,
    cc: CC,

    pub fn len(comptime tag: ArgTag, comptime val: anytype) u3 {
        return switch (tag) {
            ._ => 0,
            .n8, .@"[n8]", .r8, .e8, .u3, .cc, .@"[r8]" => if (@TypeOf(val) == void) 1 else 0,
            .n16, .@"[n16]", .r16 => if (@TypeOf(val) == void) 2 else 0,
            else => unreachable,
        };
    }

    pub fn tagFromStr(comptime arg_type: []const u8) ArgTag {
        const map = ComptimeEnumMap(ArgTag, .{
            .{ ._, "" },
            .{ .r8, "r8" },
            .{ .r8, "a" },
            .{ .@"[r8]", "[c]" },
            .{ .n8, "n8" },
            .{ .n8, "vec" },
            .{ .@"[n8]", "[n8]" },
            .{ .@"sp+e8", "sp+e8" },
            .{ .r16, "r16" },
            .{ .r16, "sp" },
            .{ .r16, "af" },
            .{ .r16, "hl" },
            .{ .@"[r16]", "[r16]" },
            .{ .@"[r16]", "[hl]" },
            .{ .@"[hl+]", "[hl+]" },
            .{ .@"[hl-]", "[hl-]" },
            .{ .@"[n16]", "[n16]" },
            .{ .n16, "n16" },
            .{ .u3, "u3" },
            .{ .cc, "cc" },
        });

        return map.fromStr(arg_type) orelse ._;
    }

    pub fn isVoid(comptime val: anytype) bool {
        return switch (@typeInfo(@TypeOf(val))) {
            .EnumLiteral => val == ._,
            else => false,
        };
    }

    pub fn init(comptime tag: ArgTag, comptime default: anytype, data: []const u8) Arg {
        if (tag != ._ and @TypeOf(default) == void) {
            switch (tag) {
                .n8, .u3, .e8 => {
                    const byte = data[0];
                    return @unionInit(Arg, @tagName(tag), @intCast(byte));
                },
                .n16 => {
                    const word = (@as(u16, data[1]) << 8) | data[0];
                    return @unionInit(Arg, @tagName(tag), word);
                },
                else => unreachable,
            }
        } else {
            return @unionInit(Arg, @tagName(tag), default);
        }
    }

    pub fn format(
        self: Arg,
        comptime fmt: []const u8,
        options: std.fmt.FormatOptions,
        writer: anytype,
    ) !void {
        _ = fmt;
        _ = options;

        const f = std.fmt.format;

        switch (self) {
            ._ => try f(writer, "{s:<4}", .{"_"}),
            .n8 => |v| try f(writer, "${X:>2}", .{v}),
            .e8 => |v| try f(writer, "${X:>2}", .{v}),
            .u3 => |v| try f(writer, "{:<4}", .{v}),
            .n16 => |v| try f(writer, "${X:0>4}", .{v}),
            .r8 => |v| try f(writer, "{s:<4}", .{@tagName(v)}),
            .r16 => |v| try f(writer, "{s:<4}", .{@tagName(v)}),
            .cc => |v| try f(writer, "{s:<4}", .{@tagName(v)}),
        }
    }
};
