const std = @import("std");
const mem = std.mem;
const trait = std.meta.trait;

pub fn ComptimeEnumMap(comptime Enum: type, comptime slice: anytype) type {
    const T = @TypeOf(slice);

    if (!trait.isIndexable(T)) @compileError("slice should be indexable");

    return struct {
        pub const data: T = slice;

        pub fn asStr(value: Enum) ?[]const u8 {
            inline for (data) |item|
                if (item[0] == value)
                    return item[1];

            return null;
        }

        pub fn fromStr(value: []const u8) ?Enum {
            inline for (data) |item|
                if (mem.eql(u8, item[1], value))
                    return item[0];

            return null;
        }
    };
}

const expectEqualsStr = std.testing.expectEqualStrings;
const expectEquals = std.testing.expectEqual;
const expect = std.testing.expect;

test "ComptimeEnumMap usage with Tuple" {
    const E = enum {
        foo,
        bar,
        fizz,
        buzz,
    };

    const tuple = .{
        .{ .foo, "Foo" },
        .{ .bar, "Bar" },
        .{ .fizz, "Fizz" },
        .{ .buzz, "Buzz" },
    };

    const map = ComptimeEnumMap(E, tuple);

    try expectEqualsStr(map.asStr(.foo).?, "Foo");
    try expectEquals(map.fromStr("Foo").?, E.foo);
    try expectEqualsStr(map.asStr(.fizz).?, "Fizz");
    try expect(map.fromStr("_") == null);
}

test "ComptimeEnumMap usage with Slice" {
    const E = enum {
        foo,
        bar,
        fizz,
        buzz,
    };

    const KV = struct { E, []const u8 };

    const slice = [_]KV{
        .{ .foo, "Foo" },
        .{ .bar, "Bar" },
        .{ .fizz, "Fizz" },
        .{ .buzz, "Buzz" },
    };

    const map = ComptimeEnumMap(E, slice);

    try expectEqualsStr(map.asStr(.foo).?, "Foo");
    try expectEquals(map.fromStr("Foo").?, E.foo);
    try expectEqualsStr(map.asStr(.fizz).?, "Fizz");
    try expectEquals(map.data.len, 4);
    try expect(map.fromStr("_") == null);
}
