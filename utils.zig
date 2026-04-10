const std = @import("std");
const t = std.testing;

pub fn Bit(comptime T: type) type {
    return struct {
        pub const bits = @typeInfo(T).Int.bits;
        pub const Overflow = struct { 
            /// Result
            T, 
            /// overflow if is 1
            u1 };

        /// Rotate right
        pub fn rotateR(value: T, shift_amt: anytype) Overflow {
            if (isSigned(@TypeOf(shift_amt))) {
                if (shift_amt < 0) return rotateL(T, value, -shift_amt);
            }
            const amt = if (shift_amt < bits) shift_amt else shift_amt % bits;

            const left = shr(value, amt);
            const right = shl(value, bits - amt);
            const overflow = @popCount(value) != @popCount(left) or shift_amt >= bits;

            return .{ left | right, @intFromBool(overflow) };
        }

        /// Rotate left
        pub fn rotateL(value: T, shift_amt: anytype) Overflow {
            if (isSigned(@TypeOf(shift_amt))) {
                if (shift_amt < 0) return rotateR(value, -shift_amt);
            }
            const amt = if (shift_amt < bits) shift_amt else shift_amt % bits;

            const left = shl(value, amt);
            const right = shr(value, bits - amt);
            const overflow = @popCount(value) != @popCount(left) or shift_amt >= bits;

            return .{ left | right, @intFromBool(overflow) };
        }

        /// Logical Shift right
        /// if the `shift_amt` is negative then it will call `shl`
        pub fn shiftR(value: T, shift_amt: anytype) Overflow {
            if (isSigned(@TypeOf(shift_amt))) {
                if (shift_amt < 0) return shl(T, value, -shift_amt);
            }
            const result = shr(value, shift_amt);
            const overflow = @popCount(value) != @popCount(result);

            return .{ result, @intFromBool(overflow) };
        }

        /// Logical Shift left
        /// if the `shift_amt` is negative then it will call `shr`
        pub fn shiftL(value: T, shift_amt: anytype) Overflow {
            if (isSigned(@TypeOf(shift_amt))) {
                if (shift_amt < 0) return shr(T, value, -shift_amt);
            }
            const result = shl(value, shift_amt);
            const overflow = @popCount(value) != @popCount(result);

            return .{ result, @intFromBool(overflow) };
        }

        /// Logical Shift right
        pub inline fn shr(value: T, shift_amt: anytype) T {
            if (shift_amt >= @typeInfo(T).Int.bits) return 0;
            return value >> @intCast(shift_amt);
        }

        /// Logical Shift left
        pub inline fn shl(value: T, shift_amt: anytype) T {
            if (shift_amt >= @typeInfo(T).Int.bits) return 0;
            return value << @intCast(shift_amt);
        }

        /// Most Significant bit
        pub inline fn msb(value: T) u1 {
            return get(value, bits - 1);
        }

        /// Arithmetic Shift right
        pub inline fn shrA(value: T) T {
            return @as(T, msb(value)) << bits - 1 | value >> 1;
        }

        /// Arithmetic Shift left
        pub inline fn shlA(value: T) T {
            return value << 1;
        }

        pub fn get(tgt: T, index: anytype) u1 {
            return @intCast((tgt >> index) & 1);
        }

        pub fn set(tgt: T, index: anytype, val: u1) @TypeOf(tgt) {
            const mask = 1 << index;

            return if (val == 1)
                (tgt | mask)
            else
                (tgt | mask) ^ mask;
        }
    };
}

pub const Bit8 = Bit(u8);
pub const Bit16 = Bit(u16);

pub inline fn isSigned(comptime T: type) bool {
    return (T == comptime_int or @typeInfo(T).Int.signedness == .signed);
}

pub inline fn isZero(val: anytype) u1 {
    return if (val == 0) 1 else 0;
}

pub fn willOverflow(comptime T: type, a: anytype, b: anytype) u1 {
    const max = (1 << @typeInfo(T).Int.bits) - 1; // @as(u8, 0xFF) or @(u16, 0xFFFF)
    return @intFromBool((a & max) + (b & max) > max);
}

pub fn willBorrow(comptime T: type, a: anytype, b: anytype) u1 {
    const max = (1 << @typeInfo(T).Int.bits) - 1; // @as(u8, 0xFF) or @(u16, 0xFFFF)
    return @intFromBool((a & max) < (b & max));
}

fn expectShift(comptime T: type, expected: Bit(T).Overflow, actual: Bit(T).Overflow) !void {
    try t.expectEqualDeep(expected, actual);
}

fn expectRotR(comptime T: type, expected: Bit(T).Overflow, val: T, amt: anytype) !void {
    try t.expectEqualDeep(expected, Bit(T).rotateR(val, amt));
}

fn expectRotL(comptime T: type, expected: Bit(T).Overflow, val: T, amt: anytype) !void {
    try t.expectEqualDeep(expected, Bit(T).rotateL(val, amt));
}
test "bit shift" {
    try expectShift(u4, .{ 0b1000, 0 }, Bit(u4).shiftR(0b1000, 0));
    try expectShift(u4, .{ 0b0100, 0 }, Bit(u4).shiftR(0b1000, 1));
    try expectShift(u4, .{ 0b0010, 0 }, Bit(u4).shiftR(0b1000, 2));
    try expectShift(u4, .{ 0b0001, 0 }, Bit(u4).shiftR(0b1000, 3));
    try expectShift(u4, .{ 0b0000, 1 }, Bit(u4).shiftR(0b1000, 4));
    try expectShift(u4, .{ 0b0000, 1 }, Bit(u4).shiftR(0b1000, 5));
    try expectShift(u4, .{ 0b0000, 1 }, Bit(u4).shiftR(0b1000, 100));

    try expectShift(u4, .{ 0b0001, 1 }, Bit(u4).shiftR(0b1100, 3));

    try expectShift(u4, .{ 0b0001, 0 }, Bit(u4).shiftL(0b0001, 0));
    try expectShift(u4, .{ 0b0010, 0 }, Bit(u4).shiftL(0b0001, 1));
    try expectShift(u4, .{ 0b0100, 0 }, Bit(u4).shiftL(0b0001, 2));
    try expectShift(u4, .{ 0b1000, 0 }, Bit(u4).shiftL(0b0001, 3));
    try expectShift(u4, .{ 0b0000, 1 }, Bit(u4).shiftL(0b0001, 4));
    try expectShift(u4, .{ 0b0000, 1 }, Bit(u4).shiftL(0b0001, 5));
    try expectShift(u4, .{ 0b0000, 1 }, Bit(u4).shiftL(0b0001, 100));

    try expectShift(u4, .{ 0b1000, 0 }, Bit(u4).shiftL(0b0100, 1));
}

test "bit rotate" {
    try expectRotR(u4, .{ 0b1110, 0 }, 0b1110, 0);
    try expectRotR(u4, .{ 0b0111, 0 }, 0b1110, 1);
    try expectRotR(u4, .{ 0b1011, 1 }, 0b1110, 2);
    try expectRotR(u4, .{ 0b1101, 1 }, 0b1110, 3);

    try expectRotR(u4, .{ 0b1110, 1 }, 0b1110, 4);
    try expectRotR(u4, .{ 0b0111, 1 }, 0b1110, 5);
    try expectRotR(u4, .{ 0b1011, 1 }, 0b1110, 6);
    try expectRotR(u4, .{ 0b1101, 1 }, 0b1110, 7);

    try expectRotR(u8, .{ 0b1101_1001, 1 }, 0b1001_1101, 4);

    try expectRotL(u4, .{ 0b1110, 0 }, 0b1110, 0);
    try expectRotL(u4, .{ 0b1101, 1 }, 0b1110, 1);
    try expectRotL(u4, .{ 0b1011, 1 }, 0b1110, 2);
    try expectRotL(u4, .{ 0b0111, 1 }, 0b1110, 3);

    try expectRotL(u5, .{ 0b00011, 1 }, 0b11000, 2);
}

test "overflow / borrow" {
    try t.expectEqual(@as(u1, 1), willOverflow(u4, 0xA, 6));
    try t.expectEqual(@as(u1, 1), willOverflow(u8, 0xFF, 1));
    try t.expectEqual(@as(u1, 0), willOverflow(u16, 0xFE, 1));
    try t.expectEqual(@as(u1, 0), willOverflow(u16, 0x1, 0xFA));

    try t.expectEqual(@as(u1, 1), willBorrow(u8, 1, 2));
    try t.expectEqual(@as(u1, 1), willBorrow(u4, 0b0111, 0b1001));
    try t.expectEqual(@as(u1, 1), willBorrow(u4, 0b1111_0111, 0b0000_1111));
    try t.expectEqual(@as(u1, 0), willBorrow(u4, 0b1111_1111, 0b0000_1111));
}

test "get / set bit" {
    var n: u8 = 0b1000_1000;
    try t.expectEqual(@as(u1, 1), Bit(u8).get(n, 3));

    try t.expectEqual(@as(u1, 1), Bit(u8).get(0b1000_1000, 3));
    try t.expectEqual(@as(u1, 1), Bit(u8).get(0b1000_1000, 7));
    try t.expectEqual(@as(u1, 0), Bit(u8).get(0b1000_1000, 0));

    var n1: u8 = 0b1000_0000;
    try t.expectEqual(@as(u8, 0b1000_1000), Bit8.set(n1, 3, 1));
    try t.expectEqual(@as(u8, 0b1000_0000), Bit8.set(0b1000_0000, 7, 1));

    try t.expectEqual(@as(u8, 0b0000_0000), Bit8.set(0b0000_1000, 3, 0));
    try t.expectEqual(@as(u8, 0b1000_0000), Bit8.set(0b1000_0000, 3, 0));

    try t.expectEqual(@as(u8, 0b1111_0111), Bit8.set(0b1111_1111, 3, 0));
}
