const std = @import("std");
const Cpu = @import("./cpu.zig");
const MemoryMap = @import("../memory_map.zig");
const Args = @import("./arg.zig").Args;
const Arg = @import("./arg.zig").Arg;
const utils = @import("../utils.zig");
const willOverflow = utils.willOverflow;
const willBorrow = utils.willBorrow;
const isZero = utils.isZero;
const Bit8 = utils.Bit8;

/// r8    Any of the 8-bit registers (A, B, C, D, E, H, L).
/// r16   Any of the general-purpose 16-bit registers (BC, DE, HL).
/// n8    8-bit integer constant.
/// n16   16-bit integer constant
/// e8    8-bit offset (-128 to 127).
/// u3    3-bit unsigned integer constant (0 to 7).
/// sp    stack pointer
/// cc    Condition codes: Z, NZ, C, NC
pub const Fn = fn (Context, Args) Result(0);

pub const Context = struct {
    cpu: *Cpu,
    mm: *MemoryMap,

    pub fn write(self: Context, arg: Arg, val: anytype) void {
        switch (arg) {
            .r8 => |reg| {
                switch (reg) {
                    .F => self.cpu.writeFlags(val),
                    else => self.cpu.write(reg, @intCast(val)),
                }
            },
            .r16 => |reg| self.cpu.writeWord(reg, @intCast(val)),
            .@"[r16]" => |reg| self.mm.write(self.cpu.readWord(reg), val),
            .@"[hl+]" => |hl| {
                const addr = self.cpu.readWord(hl);
                self.mm.write(addr, val);
                self.cpu.writeWord(hl, addr +% 1);
            },
            .@"[hl-]" => |hl| {
                const addr = self.cpu.readWord(hl);
                self.mm.write(addr, val);
                self.cpu.writeWord(hl, addr -% 1);
            },
            .@"[c]" => |c| self.mm.write(MemoryMap.IOAddr + self.cpu.read(c), val),
            .@"[n8]" => |n8| self.mm.write(MemoryMap.IOAddr + n8, val),
            else => unreachable,
        }
    }

    pub fn read(self: Context, comptime T: type, arg: Arg) T {
        const value = switch (arg) {
            .r8 => |reg| self.cpu.read(reg),
            .r16 => |reg| self.cpu.readWord(reg),
            .@"sp+e8" => |e8| self.cpu.readWord(.SP) +% e8,
            .n8 => |n8| n8,
            .n16 => |n16| n16,
            .@"[r16]" => |reg| self.mm.read(self.cpu.readWord(reg)),
            .@"[hl+]" => |hl| blk: {
                const addr = self.cpu.readWord(hl);
                self.cpu.writeWord(hl, addr +% 1);
                break :blk self.mm.read(addr);
            },
            .@"[hl-]" => |hl| blk: {
                const addr = self.cpu.readWord(hl);
                self.cpu.writeWord(hl, addr -% 1);
                break :blk self.mm.read(addr);
            },
            .@"[c]" => |c| self.mm.read(MemoryMap.IOAddr + self.cpu.read(c)),
            .@"[n8]" => |n8| self.mm.read(MemoryMap.IOAddr + n8),
            else => unreachable,
        };

        return @intCast(value);
    }

    pub inline fn flag(self: Context, name: Cpu.Flag) u1 {
        return self.cpu.readFlag(name);
    }

    pub fn evalCC(self: Context, arg: Arg) bool {
        return switch (arg) {
            .cc => |CC| switch (CC) {
                .Z => self.flag(.Z) == 1,
                .NZ => self.flag(.Z) == 0,
                .C => self.flag(.C) == 1,
                .NC => self.flag(.C) == 0,
            },
            else => unreachable,
        };
    }
};

pub fn Result(comptime clock_cycles: anytype) type {
    const T = @TypeOf(clock_cycles);

    const cycles = blk: {
        if (T == comptime_int) {
            break :blk [1]u8{clock_cycles};
        } else {
            break :blk [2]u8{ clock_cycles[0], clock_cycles[1] };
        }
    };

    return struct {
        pub const clocks: []const u8 = &cycles;
        cycles: u8 = cycles[0],
    };
}

// 8bit Arithmetic and Logic
pub fn @"adc a,r8"(ctx: Context, args: Args) Result(1) {
    do.adc(ctx, args[0], args[1]);
    return .{};
}
pub fn @"adc a,[hl]"(ctx: Context, args: Args) Result(2) {
    do.adc(ctx, args[0], args[1]);
    return .{};
}
pub fn @"adc a,n8"(ctx: Context, args: Args) Result(2) {
    do.adc(ctx, args[0], args[1]);
    return .{};
}

pub fn @"add a,r8"(ctx: Context, args: Args) Result(1) {
    do.add(ctx, args[0], args[1]);
    return .{};
}
pub fn @"add a,[hl]"(ctx: Context, args: Args) Result(2) {
    do.add(ctx, args[0], args[1]);
    return .{};
}
pub fn @"add a,n8"(ctx: Context, args: Args) Result(2) {
    do.add(ctx, args[0], args[1]);
    return .{};
}

pub fn @"sub a,r8"(ctx: Context, args: Args) Result(1) {
    do.sub(ctx, args[0], args[1]);
    return .{};
}
pub fn @"sub a,[hl]"(ctx: Context, args: Args) Result(2) {
    do.sub(ctx, args[0], args[1]);
    return .{};
}
pub fn @"sub a,n8"(ctx: Context, args: Args) Result(2) {
    do.sub(ctx, args[0], args[1]);
    return .{};
}
pub fn @"sbc a,r8"(ctx: Context, args: Args) Result(1) {
    do.sbc(ctx, args[0], args[1]);
    return .{};
}
pub fn @"sbc a,[hl]"(ctx: Context, args: Args) Result(2) {
    do.sbc(ctx, args[0], args[1]);
    return .{};
}
pub fn @"sbc a,n8"(ctx: Context, args: Args) Result(2) {
    do.sbc(ctx, args[0], args[1]);
    return .{};
}

pub fn @"and a,r8"(ctx: Context, args: Args) Result(1) {
    do._and(ctx, args[0], args[1]);
    return .{};
}
pub fn @"and a,[hl]"(ctx: Context, args: Args) Result(2) {
    do._and(ctx, args[0], args[1]);
    return .{};
}
pub fn @"and a,n8"(ctx: Context, args: Args) Result(2) {
    do._and(ctx, args[0], args[1]);
    return .{};
}

pub fn @"or a,r8"(ctx: Context, args: Args) Result(1) {
    do._or(ctx, args[0], args[1]);
    return .{};
}
pub fn @"or a,[hl]"(ctx: Context, args: Args) Result(2) {
    do._or(ctx, args[0], args[1]);
    return .{};
}
pub fn @"or a,n8"(ctx: Context, args: Args) Result(2) {
    do._or(ctx, args[0], args[1]);
    return .{};
}

pub fn @"xor a,r8"(ctx: Context, args: Args) Result(1) {
    do.xor(ctx, args[0], args[1]);
    return .{};
}
pub fn @"xor a,[hl]"(ctx: Context, args: Args) Result(2) {
    do.xor(ctx, args[0], args[1]);
    return .{};
}
pub fn @"xor a,n8"(ctx: Context, args: Args) Result(2) {
    do.xor(ctx, args[0], args[1]);
    return .{};
}

pub fn @"cp a,r8"(ctx: Context, args: Args) Result(1) {
    do.cp(ctx, args[0], args[1]);
    return .{};
}
pub fn @"cp a,[hl]"(ctx: Context, args: Args) Result(2) {
    do.cp(ctx, args[0], args[1]);
    return .{};
}
pub fn @"cp a,n8"(ctx: Context, args: Args) Result(2) {
    do.cp(ctx, args[0], args[1]);
    return .{};
}

pub fn @"dec r8"(ctx: Context, args: Args) Result(1) {
    do.dec(ctx, args[0]);
    return .{};
}
pub fn @"dec [hl]"(ctx: Context, args: Args) Result(3) {
    do.dec(ctx, args[0]);
    return .{};
}
pub fn @"inc r8"(ctx: Context, args: Args) Result(1) {
    do.inc(ctx, args[0]);
    return .{};
}
pub fn @"inc [hl]"(ctx: Context, args: Args) Result(3) {
    do.inc(ctx, args[0]);
    return .{};
}

// 16bit arithmetic and logic
pub fn @"add hl,r16"(ctx: Context, args: Args) Result(2) {
    do.add16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"dec r16"(ctx: Context, args: Args) Result(2) {
    do.dec16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"inc r16"(ctx: Context, args: Args) Result(2) {
    do.inc16(ctx, args[0], args[1]);
    return .{};
}

// Bit operations
pub fn @"bit u3,r8"(ctx: Context, args: Args) Result(2) {
    do.bit(ctx, args[0], args[1]);
    return .{};
}
pub fn @"bit u3,[hl]"(ctx: Context, args: Args) Result(4) {
    do.bit(ctx, args[0], args[1]);
    return .{};
}
pub fn @"res u3,r8"(ctx: Context, args: Args) Result(2) {
    do.res(ctx, args[0], args[1]);
    return .{};
}
pub fn @"res u3,[hl]"(ctx: Context, args: Args) Result(4) {
    do.res(ctx, args[0], args[1]);
    return .{};
}
pub fn @"set u3,r8"(ctx: Context, args: Args) Result(2) {
    do.set(ctx, args[0], args[1]);
    return .{};
}
pub fn @"set u3,[hl]"(ctx: Context, args: Args) Result(4) {
    do.set(ctx, args[0], args[1]);
    return .{};
}
pub fn @"swap r8"(ctx: Context, args: Args) Result(2) {
    do.swap(ctx, args[0]);
    return .{};
}
pub fn @"swap [hl]"(ctx: Context, args: Args) Result(4) {
    do.swap(ctx, args[0]);
    return .{};
}

// Bit shift
pub fn @"rl r8"(ctx: Context, args: Args) Result(2) {
    do.rl(ctx, args[0]);
    return .{};
}
pub fn @"rl [hl]"(ctx: Context, args: Args) Result(4) {
    do.rl(ctx, args[0]);
    return .{};
}
pub fn rla(ctx: Context, args: Args) Result(1) {
    do.rla(ctx, args[0]);
    return .{};
}
pub fn @"rlc r8"(ctx: Context, args: Args) Result(2) {
    do.rlc(ctx, args[0]);
    return .{};
}
pub fn @"rlc [hl]"(ctx: Context, args: Args) Result(4) {
    do.rlc(ctx, args[0]);
    return .{};
}
pub fn rlca(ctx: Context, args: Args) Result(1) {
    do.rlca(ctx, args[0]);
    return .{};
}
pub fn @"rr r8"(ctx: Context, args: Args) Result(2) {
    do.rr(ctx, args[0]);
    return .{};
}
pub fn @"rr [hl]"(ctx: Context, args: Args) Result(4) {
    do.rr(ctx, args[0]);
    return .{};
}
pub fn rra(ctx: Context, args: Args) Result(1) {
    do.rra(ctx, args[0]);
    return .{};
}
pub fn @"rrc r8"(ctx: Context, args: Args) Result(2) {
    do.rrc(ctx, args[0]);
    return .{};
}
pub fn @"rrc [hl]"(ctx: Context, args: Args) Result(4) {
    do.rrc(ctx, args[0]);
    return .{};
}
pub fn rrca(ctx: Context, args: Args) Result(1) {
    do.rrca(ctx, args[0]);
    return .{};
}
pub fn @"sla r8"(ctx: Context, args: Args) Result(2) {
    do.sla(ctx, args[0]);
    return .{};
}
pub fn @"sla [hl]"(ctx: Context, args: Args) Result(4) {
    do.sla(ctx, args[0]);
    return .{};
}
pub fn @"sra r8"(ctx: Context, args: Args) Result(2) {
    do.sra(ctx, args[0]);
    return .{};
}
pub fn @"sra [hl]"(ctx: Context, args: Args) Result(4) {
    do.sra(ctx, args[0]);
    return .{};
}
pub fn @"srl r8"(ctx: Context, args: Args) Result(2) {
    do.srl(ctx, args[0]);
    return .{};
}
pub fn @"srl [hl]"(ctx: Context, args: Args) Result(4) {
    do.srl(ctx, args[0]);
    return .{};
}

// Load
pub fn @"ld r8,r8"(ctx: Context, args: Args) Result(1) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld r8,n8"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld [hl],r8"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld [hl],n8"(ctx: Context, args: Args) Result(3) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld r8,[hl]"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld [r16],a"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld [n16],a"(ctx: Context, args: Args) Result(4) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld a,[r16]"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld a,[n16]"(ctx: Context, args: Args) Result(4) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld [hl+],a"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld [hl-],a"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld a,[hl+]"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld a,[hl-]"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld r16,n16"(ctx: Context, args: Args) Result(3) {
    do.ld16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ldh a,[n8]"(ctx: Context, args: Args) Result(3) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ldh a,[c]"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ldh [n8],a"(ctx: Context, args: Args) Result(3) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ldh [c],a"(ctx: Context, args: Args) Result(2) {
    do.ld(ctx, args[0], args[1]);
    return .{};
}

// Jumps and Subroutines
pub fn @"call n16"(ctx: Context, args: Args) Result(6) {
    do.call(ctx, args[0]);
    return .{};
}
pub fn @"call cc,n16"(ctx: Context, args: Args) Result(.{ 3, 6 }) {
    if (ctx.evalCC(args[0])) {
        do.call(ctx, args[1]);
        return .{ .cycles = 6 };
    }
    return .{ .cycles = 3 };
}
pub fn @"jp hl"(ctx: Context, args: Args) Result(1) {
    do.jp(ctx, args[0]);
    return .{};
}
pub fn @"jp n16"(ctx: Context, args: Args) Result(3) {
    do.jp(ctx, args[0]);
    return .{};
}
pub fn @"jp cc,n16"(ctx: Context, args: Args) Result(.{ 3, 4 }) {
    if (ctx.evalCC(args[0])) {
        do.jp(ctx, args[1]);
        return .{ .cycles = 4 };
    }
    return .{ .cycles = 3 };
}
pub fn @"jr n8"(ctx: Context, args: Args) Result(3) {
    do.jp(ctx, args[0]);
    return .{};
}
pub fn @"jr cc,n8"(ctx: Context, args: Args) Result(.{ 2, 3 }) {
    if (ctx.evalCC(args[0])) {
        do.jp(ctx, args[1]);
        return .{ .cycles = 3 };
    }
    return .{ .cycles = 2 };
}
pub fn @"ret cc"(ctx: Context, args: Args) Result(.{ 2, 5 }) {
    if (ctx.evalCC(args[0])) {
        do.ret(ctx);
        return .{ .cycles = 5 };
    }
    return .{ .cycles = 2 };
}
pub fn ret(ctx: Context, _: Args) Result(4) {
    do.ret(ctx);
    return .{};
}
pub fn reti(ctx: Context, _: Args) Result(4) {
    do.ei(ctx);
    do.ret(ctx);
    return .{};
}
pub fn @"rst vec"(ctx: Context, args: Args) Result(4) {
    do.call(ctx, args[0]);
    return .{};
}

// Stack operations
pub fn @"add hl,sp"(ctx: Context, args: Args) Result(2) {
    do.add16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"add sp,e8"(ctx: Context, args: Args) Result(-1) {
    do.add(ctx, args[0], args[1]);
    return .{};
}
pub fn @"dec sp"(ctx: Context, args: Args) Result(2) {
    do.dec16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"inc sp"(ctx: Context, args: Args) Result(2) {
    do.inc16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld sp,n16"(ctx: Context, args: Args) Result(3) {
    do.ld16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld [n16],sp"(ctx: Context, args: Args) Result(5) {
    do.ld16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld hl,sp+e8"(ctx: Context, args: Args) Result(3) {
    do.ld16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"ld sp,hl"(ctx: Context, args: Args) Result(2) {
    do.ld16(ctx, args[0], args[1]);
    return .{};
}
pub fn @"pop af"(ctx: Context, args: Args) Result(3) {
    do.pop(ctx, args[0]);
    return .{};
}
pub fn @"pop r16"(ctx: Context, args: Args) Result(3) {
    do.pop(ctx, args[0]);
    return .{};
}
pub fn @"push af"(ctx: Context, args: Args) Result(4) {
    do.push(ctx, args[0]);
    return .{};
}
pub fn @"push r16"(ctx: Context, args: Args) Result(4) {
    do.push(ctx, args[0]);
    return .{};
}

// Misc
pub fn ccf(ctx: Context, _: Args) Result(1) {
    do.ccf(ctx);
    return .{};
}
pub fn cpl(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn daa(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn di(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn ei(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn halt(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn nop(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn scf(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn @"stop n8"(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}

pub fn prefix(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}
pub fn illegal(ctx: Context, args: Args) Result(-1) {
    _ = args[0];
    _ = ctx;
}

const do = struct {
    const A = Arg{ .r8 = .A };
    const F = Arg{ .r8 = .F };
    const SP = Arg{ .r16 = .SP };
    const PC = Arg{ .r16 = .PC };

    pub fn adc(ctx: Context, arg1: Arg, arg2: Arg) void {
        const a = ctx.read(u8, arg1);
        const b = ctx.read(u8, arg2);
        const fc = ctx.flag(.C);
        const result = a +% b +% fc;

        ctx.write(arg1, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = willOverflow(u4, a +% b, fc) | willOverflow(u4, a, b +% fc),
            .c = willOverflow(u8, a +% b, fc) | willOverflow(u8, a, b +% fc),
        });
    }

    pub fn add(ctx: Context, dest: Arg, src: Arg) void {
        const a = ctx.read(u8, dest);
        const b = ctx.read(u8, src);
        const result = a +% b;

        ctx.write(dest, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = willOverflow(u4, a, b),
            .c = willOverflow(u8, a, b),
        });
    }

    pub fn add16(ctx: Context, dest: Arg, src: Arg) void {
        const a = ctx.read(u16, dest);
        const b = ctx.read(u16, src);
        const result = a +% b;

        ctx.write(dest, result);

        ctx.write(F, .{
            .n = 0,
            .h = willOverflow(u12, a, b),
            .c = willOverflow(u16, a, b),
        });
    }

    pub fn sub(ctx: Context, dest: Arg, src: Arg) void {
        const a = ctx.read(u8, dest);
        const b = ctx.read(u8, src);
        const result = a -% b;

        ctx.write(dest, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 1,
            .h = willBorrow(u4, a, b),
            .c = willBorrow(u8, a, b),
        });
    }

    pub fn sbc(ctx: Context, dest: Arg, src: Arg) void {
        const a = ctx.read(u8, dest);
        const b = ctx.read(u8, src);
        const fc = ctx.flag(.C);
        const result = a -% b -% fc;

        ctx.write(dest, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 1,
            .h = willBorrow(u4, a -% b, fc) | willBorrow(u4, a, b -% fc),
            .c = willBorrow(u8, a -% b, fc) | willBorrow(u8, a, b -% fc),
        });
    }

    pub fn _and(ctx: Context, dest: Arg, src: Arg) void {
        const a = ctx.read(u8, dest);
        const b = ctx.read(u8, src);
        const result = a & b;

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 1,
            .c = 0,
        });
    }

    pub fn _or(ctx: Context, dest: Arg, src: Arg) void {
        const a = ctx.read(u8, dest);
        const b = ctx.read(u8, src);
        const result = a | b;

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = 0,
        });
    }

    pub fn xor(ctx: Context, dest: Arg, src: Arg) void {
        const a = ctx.read(u8, dest);
        const b = ctx.read(u8, src);
        const result = a ^ b;

        ctx.write(dest, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = 0,
        });
    }

    pub fn cp(ctx: Context, arg1: Arg, arg2: Arg) void {
        const a = ctx.read(u8, arg1);
        const b = ctx.read(u8, arg2);
        const result = a -% b;

        ctx.write(F, .{
            .z = isZero(result),
            .n = 1,
            .h = willBorrow(u4, a, b),
            .c = willBorrow(u8, a, b),
        });
    }

    pub fn dec(ctx: Context, arg: Arg) void {
        const a = ctx.read(u8, arg);
        const result = a -% 1;

        ctx.write(u8, arg, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 1,
            .h = willBorrow(u4, a, 1),
        });
    }

    pub fn dec16(ctx: Context, arg: Arg) void {
        const a = ctx.read(u8, arg);
        const result = a -% 1;

        ctx.write(u8, arg, result);
    }

    pub fn inc(ctx: Context, arg: Arg) void {
        const a = ctx.read(u8, arg);
        const result = a +% 1;

        ctx.write(u8, arg, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 1,
            .h = willBorrow(u4, a, 1),
        });
    }

    pub fn inc16(ctx: Context, arg: Arg) void {
        const a = ctx.read(u8, arg);
        const result = a +% 1;

        ctx.write(arg, result);
    }

    pub fn bit(ctx: Context, arg1: Arg, arg2: Arg) void {
        const bit_n = ctx.read(u3, arg1);
        const tgt = ctx.read(u8, arg2);

        ctx.write(F, .{
            .z = isZero(Bit8.get(tgt, bit_n)),
            .n = 0,
            .h = 1,
        });
    }

    pub fn res(ctx: Context, arg1: Arg, dest: Arg) void {
        const index = ctx.read(u3, arg1);
        const n8 = ctx.read(u8, dest);
        const result = Bit8.set(n8, index, 0);

        ctx.write(dest, result);
    }

    pub fn set(ctx: Context, arg1: Arg, dest: Arg) void {
        const index = ctx.read(u3, arg1);
        const n8 = ctx.read(u8, dest);
        const result = Bit8.set(n8, index, 1);

        ctx.write(dest, result);
    }

    pub fn swap(ctx: Context, dest: Arg) void {
        const n8 = ctx.read(u8, dest);
        const result = Bit8.rotateR(u8, n8, 4)[0];

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = 0,
        });
    }

    pub fn rotLThroughCarry(ctx: Context, dest: Arg) Bit8.Overflow {
        const n8 = ctx.read(u8, dest);
        const fc = ctx.flag(.C);
        const result = Bit8.shl(n8, fc) | fc;
        const overflow = Bit8.get(n8, 7);

        ctx.write(dest, result);

        return .{ result, overflow };
    }
    pub fn rotRThroughCarry(ctx: Context, dest: Arg) Bit8.Overflow {
        const n8 = ctx.read(u8, dest);
        const fc = ctx.flag(.C);
        const result = Bit8.shl(fc, 7) | Bit8.shr(n8, fc);
        const overflow = Bit8.get(n8, 0);

        ctx.write(dest, result);

        return .{ result, overflow };
    }
    pub fn rotL(ctx: Context, dest: Arg) void {
        const n8 = ctx.read(u8, dest);
        const r = Bit8.rotateL(n8, 1);
        const result = r[0];
        const overflow = r[1];

        ctx.write(dest, result);

        return .{ result, overflow };
    }

    pub fn rotR(ctx: Context, dest: Arg) Bit8.Overflow {
        const n8 = ctx.read(u8, dest);
        const r = Bit8.rotateR(n8, 1);
        const result = r[0];
        const overflow = r[1];

        ctx.write(dest, result);

        return .{ result, overflow };
    }

    pub fn rl(ctx: Context, dest: Arg) void {
        const r = rotLThroughCarry(ctx, dest);
        const result = r[0];
        const fc = r[1];

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn rr(ctx: Context, dest: Arg) void {
        const r = rotRThroughCarry(ctx, dest);
        const result = r[0];
        const fc = r[1];

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn rla(ctx: Context, dest: Arg) void {
        const fc = rotLThroughCarry(ctx, dest)[1];

        ctx.write(F, .{
            .z = 0,
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn rra(ctx: Context, dest: Arg) void {
        const fc = rotRThroughCarry(ctx, dest)[1];

        ctx.write(F, .{
            .z = 0,
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn rlc(ctx: Context, dest: Arg) void {
        const r = rotL(ctx, dest);
        const result = r[0];
        const fc = r[1];

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn rlca(ctx: Context, dest: Arg) void {
        const fc = rotL(ctx, dest)[1];

        ctx.write(F, .{
            .z = 0,
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn rrc(ctx: Context, dest: Arg) void {
        const r = rotR(ctx, dest);
        const result = r[0];
        const fc = r[1];

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn rrca(ctx: Context, dest: Arg) void {
        const r = rotR(ctx, dest);
        const fc = r[1];

        ctx.write(F, .{
            .z = 0,
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn sla(ctx: Context, dest: Arg) void {
        const n8 = ctx.read(u8, dest);
        const r = Bit8.shlA(n8);
        const result = r[0];
        const fc = r[1];
        ctx.write(dest, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn sra(ctx: Context, dest: Arg) void {
        const n8 = ctx.read(u8, dest);
        const r = Bit8.shrA(n8);
        const result = r[0];
        const fc = r[1];
        ctx.write(dest, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn srl(ctx: Context, dest: Arg) void {
        const n8 = ctx.read(u8, dest);
        const r = Bit8.shr(n8, 1);
        const result = r[0];
        const fc = r[1];
        ctx.write(dest, result);

        ctx.write(F, .{
            .z = isZero(result),
            .n = 0,
            .h = 0,
            .c = fc,
        });
    }
    pub fn ld(ctx: Context, dest: Arg, src: Arg) void {
        ctx.write(dest, ctx.read(u8, src));
    }
    pub fn ld16(ctx: Context, dest: Arg, src: Arg) void {
        ctx.write(dest, ctx.read(u16, src));
    }
    pub fn push(ctx: Context, addr: Arg) void {
        ctx.write(u16, SP, ctx.read(u16, SP) -% 2);
        ctx.write(u16, SP, ctx.read(u16, addr));
    }
    pub fn pop(ctx: Context, dest: Arg) void {
        ctx.write(u16, dest, ctx.read(u16, SP));
        ctx.write(u16, SP, ctx.read(u16, SP) +% 2);
    }
    pub fn jp(ctx: Context, addr: Arg) void {
        ctx.write(PC, ctx.read(u16, addr));
    }
    pub fn call(ctx: Context, addr: Arg) void {
        push(ctx, addr);
        jp(ctx, addr);
    }
    pub fn ret(ctx: Context) void {
        pop(ctx, PC);
    }
    pub fn ei(ctx: Context) void {
        ctx.cpu.ime = true;
    }
    pub fn di(ctx: Context) void {
        ctx.cpu.ime = false;
    }

    pub fn ccf(ctx: Context) void {
        ctx.write(F, .{
            .n = 0,
            .h = 0,
            .c = if (ctx.flag(.c) == 1) 0 else 1,
        });
    }

    pub fn daa(ctx: Context) void {
        var a = ctx.read(u8, A);
        var carry = ctx.flag(.c);

        if (ctx.flag(.n) == 1) {
            // sub -> daa
            if (ctx.flag(.h) == 1)
                a -%= 0x6;

            if (carry == 1)
                a -%= 0x60;
        } else {
            // add -> daa
            if (ctx.flag(.h) == 1 or (a >> 0 & 0xF) > 0x9)
                carry |= willOverflow(u8, a, 0x6);

            if (ctx.flag(.c) == 1 or (a >> 4 & 0xF) > 0x9)
                carry |= willOverflow(u8, a, 0x6);
        }

        ctx.write(F, .{
            .z = isZero(a),
            .h = 0,
            .c = carry,
        });
    }

    pub fn cpl(ctx: Context) void {
        const a = ctx.read(u8, A);
        ctx.write(u8, A, ~a);
    }

    pub fn scf(ctx: Context) void {
        ctx.write(F, .{
            .n = 0,
            .h = 0,
            .c = 1,
        });
    }
};
