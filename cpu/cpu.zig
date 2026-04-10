const std = @import("std");
const t = std.testing;
const MemoryMap = @import("../memory_map.zig");

const Cpu = @This();

const FREQUENCY: usize = 4_194_304;

pub const Reg8 = enum(u4) { A, F, B, C, D, E, H, L };

pub const Reg16 = enum(u4) { AF, BC, DE, HL, SP, PC };

pub const Flag = enum(u4) { c, h, n, z };

const Registers = packed union {
    raw: u96,
    n8: packed struct(u64) {
        A: u8,
        F: packed struct(u8) {
            @"pad 0..3": u4 = 0,
            /// Carry flag
            c: u1,
            /// substraction flag (BCD)
            h: u1,
            /// Half Carry flag (BCD)
            n: u1,
            /// zero flag
            z: u1,
        },
        B: u8,
        C: u8,
        D: u8,
        E: u8,
        H: u8,
        L: u8,
    },
    n16: packed struct(u96) {
        AF: u16,
        BC: u16,
        DE: u16,
        HL: u16,
        SP: u16,
        PC: u16,
    },
};

r: Registers,
ime: bool,
cycle_accum: u8,

pub fn set(self: *const Cpu, flags: PartialFlags) void {
    self.r.flag.c = flags.c;
    self.r.flag.h = flags.h;
    self.r.flag.n = flags.n;
    self.r.flag.z = flags.z;
}

pub fn init() Cpu {
    return .{
        .r = .{ .raw = 0 },
        .ime = true,
        .cycle_accum = 0,
    };
}

pub fn read(self: *const Cpu, reg: Reg8) u8 {
    return std.mem.asBytes(&self.r)[@intFromEnum(reg)];
}

pub fn write(self: *Cpu, reg: Reg8, byte: u8) void {
    std.mem.asBytes(&self.r)[@intFromEnum(reg)] = byte;
}

pub fn readWord(self: *const Cpu, addr: Reg16) u16 {
    return std.mem.asBytes(&self.r)[@intFromEnum(addr) * 2];
}

pub fn writeWord(self: *Cpu, addr: Reg16, word: u16) void {
    std.mem.bytesAsSlice(u16, std.mem.asBytes(&self.r))[@intFromEnum(addr)] = word;
}

pub fn readFlag(self: *const Cpu, flag: Flag) u1 {
    return switch (flag) {
        .c => self.r.n8.F.c,
        .h => self.r.n8.F.h,
        .n => self.r.n8.F.n,
        .z => self.r.n8.F.z,
    };
}

pub fn writeFlag(self: *Cpu, flag: Flag, val: u1) u1 {
    switch (flag) {
        .c => self.r.n8.F.c = val,
        .h => self.r.n8.F.h = val,
        .n => self.r.n8.F.n = val,
        .z => self.r.n8.F.z = val,
    }
}

pub const PartialFlags = packed struct {
    c: ?u1 = null,
    h: ?u1 = null,
    n: ?u1 = null,
    z: ?u1 = null,
};

pub fn writeFlags(self: *Cpu, flags: PartialFlags) void {
    var F = &self.r.n8.F;

    F.c = flags.c orelse F.c;
    F.h = flags.h orelse F.h;
    F.n = flags.n orelse F.n;
    F.z = flags.z orelse F.z;
}

pub const InterruptEnable = packed struct(u8) {
    vblank: bool,
    lcd_status: bool,
    timer: bool,
    serial: bool,
    joypad: bool,
    @"pad 5..7": u3,
};

test "cpu flag" {
    var cpu = init();

    cpu.write(.A, 10);
    try t.expectEqual(@as(u8, 10), cpu.r.n8.A);

    cpu.r.n8.A = 0xFF;
    cpu.r.n8.F.z = 0;

    try t.expectEqual(@as(u8, 0xFF), cpu.r.n8.A);
    try t.expectEqual(@as(u1, 0), cpu.r.n8.F.z);

    cpu.r.n8.F.z = 1;
    try t.expectEqual(@as(u1, 1), cpu.r.n8.F.z);

    cpu.r.n16.HL = 0xCAFE;
    try t.expectEqual(@as(u16, 0xCAFE), cpu.r.n16.HL);

    var hl: Reg16 = .HL;
    cpu.writeWord(hl, 0xdead);
    try t.expectEqual(@as(u16, 0xDEAD), cpu.r.n16.HL);
}
