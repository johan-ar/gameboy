const std = @import("std");
const print = std.debug.print;
const assert = std.debug.assert;
const fs = std.fs;
const heap = std.heap;
const json = std.json;
const builtin = @import("builtin");
const Allocator = std.mem.Allocator;
const trait = std.meta.trait;

const GB = struct {};

const header_start = 0x100;
const header_end = 0x14F;
const header_len = (header_end - header_start) + 1;

const CartridgeReader = struct {
    const Self = @This();

    pub const endian = std.builtin.Endian.big;

    bytes: []const u8,

    pub fn init(bytes: []const u8) Self {
        return .{ .bytes = bytes };
    }

    pub fn slice(self: *const Self, start_addr: usize, end_addr: usize) []const u8 {
        assert(end_addr < self.bytes.len);
        return self.bytes[start_addr..end_addr];
    }

    pub fn readRange(self: *const Self, start_addr: usize, comptime len: usize) [len]u8 {
        assert(start_addr + len < self.bytes.len);
        const array = self.bytes[start_addr..][0..len];

        assert(array.len == len);

        return array.*;
    }

    pub fn readInt(self: *const Self, comptime Int: type, addr: usize) Int {
        const size = @sizeOf(Int);
        const end = addr + size;
        const sub_slice = self.bytes[addr..end];

        assert(sub_slice.len == size);

        return std.mem.readVarInt(Int, sub_slice, endian);
    }

    pub fn readByte(self: *const Self, addr: usize) u8 {
        return self.bytes[addr];
    }
};

const CartridgeHeader = struct {
    const Self = @This();

    pub const Type = enum(u8) {
        ROM_ONLY = 0x00,
        MBC1 = 0x01,
        MBC1_RAM = 0x02,
        MBC1_RAM_BATTERY = 0x03,
        MBC2 = 0x05,
        MBC2_BATTERY = 0x06,
        ROM_RAM_1 = 0x08,
        ROM_RAM_BATTERY_1 = 0x09,
        MMM01 = 0x0B,
        MMM01_RAM = 0x0C,
        MMM01_RAM_BATTERY = 0x0D,
        MBC3_TIMER_BATTERY = 0x0F,
        MBC3_TIMER_RAM_BATTERY_2 = 0x10,
        MBC3 = 0x11,
        MBC3_RAM_2 = 0x12,
        MBC3_RAM_BATTERY_2 = 0x13,
        MBC5 = 0x19,
        MBC5_RAM = 0x1A,
        MBC5_RAM_BATTERY = 0x1B,
        MBC5_RUMBLE = 0x1C,
        MBC5_RUMBLE_RAM = 0x1D,
        MBC5_RUMBLE_RAM_BATTERY = 0x1E,
        MBC6 = 0x20,
        MBC7_SENSOR_RUMBLE_RAM_BATTERY = 0x22,
        POCKET_CAMERA = 0xFC,
        BANDAI_TAMA5 = 0xFD,
        HuC3 = 0xFE,
        HuC1_RAM_BATTERY = 0xFF,
    };

    /// 0x134-0x142 (cartridge title) (0x143 is shared with the cgb flag)
    title: [15]u8,
    /// 0x143 (cgb flag)
    cgb: u8,
    /// 0x144-0x145 (new licensee code)
    new_licensee_code: u16,
    /// 0x146 (sgb `flag)
    sgb: u16,
    /// 0x147 (cartridge type)
    cartridge_type: Type,
    /// 0x148 (ROM size)
    rom_size: u8,
    /// 0x149 (RAM size)
    ram_size: u8,
    /// 0x14A (destination code)
    destination_code: u8,
    /// 0x14B (old licensee code)
    old_licensee_code: u8,
    /// 0x14C (mask rom version)
    mask_rom_version: u8,
    /// 0x14D (header checksum)
    header_checksum: u8,
    /// 0x14E-0x14F (global checksum)
    global_checksum: u16,

    pub fn init(cartridge: CartridgeReader) Self {
        const ctype: Type = @enumFromInt(cartridge.readByte(0x0148));

        return .{
            .title = cartridge.readRange(0x0134, 15),
            .cgb = cartridge.readByte(0x0143),
            .new_licensee_code = cartridge.readInt(u16, 0x0144),
            .sgb = cartridge.readByte(0x0146),
            .cartridge_type = ctype,
            .rom_size = cartridge.readByte(0x0148),
            .ram_size = cartridge.readByte(0x0149),
            .destination_code = cartridge.readByte(0x014a),
            .old_licensee_code = cartridge.readByte(0x014b),
            .mask_rom_version = cartridge.readByte(0x014c),
            .header_checksum = cartridge.readByte(0x014d),
            .global_checksum = cartridge.readInt(u16, 0x014e),
        };
    }

    pub fn romSizeKiB(self: Self) u64 {
        return 32 * std.math.shl(u64, 1, self.rom_size);
    }

    pub fn ramSizeKiB(self: Self) u64 {
        return switch (self.rom_size) {
            0x00 => 0, // No RAM
            0x01 => 2, // Unused 2KiB?
            0x02 => 8, // 1 bank
            0x03 => 32, // 4 bank of 8 KiB
            0x04 => 128, // 16 bank of 8 KiB
            0x05 => 64, // 8 bank of 8 KiB
            else => 0,
        };
    }
};

///
/// This keep a dictionary with all possible operation codes and instructions for GameBoy
const OpcodeTable = struct {
    const Self = @This();
    pub const InstructionMap = std.AutoArrayHashMap(u8, Instruction);

    /// 0xCB prefix byte that represents the `cb_prefixed` instruction map
    pub const xCB: u8 = 0xCB;

    arena: std.heap.ArenaAllocator,

    /// map of regular instructions
    unprefixed: InstructionMap,
    /// map of 0xCB prefixed instructions
    cb_prefixed: InstructionMap,

    pub fn init(allocator: Allocator) !Self {
        var opcodes_file = try fs.cwd().openFile("./opcodes.json", .{});
        defer opcodes_file.close();

        const opcodes_buffer = try opcodes_file.readToEndAlloc(allocator, (try fs.File.stat(opcodes_file)).size);
        defer allocator.free(opcodes_buffer);

        var arena = heap.ArenaAllocator.init(allocator);

        var opcode_json = try std.json.parseFromSlice(struct {
            unprefixed: std.json.Value,
            cb_prefixed: std.json.Value,
        }, arena.allocator(), opcodes_buffer, .{
            .allocate = .alloc_if_needed,
            .ignore_unknown_fields = true,
        });
        defer opcode_json.deinit();

        var unprefixed = InstructionMap.init(arena.allocator());
        try unprefixed.ensureTotalCapacity(256);

        var cb_prefixed = InstructionMap.init(arena.allocator());
        try cb_prefixed.ensureTotalCapacity(256);

        var it = opcode_json.value.unprefixed.object.iterator();
        while (it.next()) |*entry| {
            var instruction = try json.parseFromValueLeaky(
                Instruction,
                arena.allocator(),
                entry.value_ptr.*,
                .{ .allocate = .alloc_if_needed, .ignore_unknown_fields = true },
            );

            instruction.opcode = try std.fmt.parseInt(u8, entry.key_ptr.*, 0);
            unprefixed.putAssumeCapacity(instruction.opcode, instruction);
        }

        it = opcode_json.value.cb_prefixed.object.iterator();
        while (it.next()) |*entry| {
            var instruction = try json.parseFromValueLeaky(
                Instruction,
                arena.allocator(),
                entry.value_ptr.*,
                .{ .allocate = .alloc_if_needed, .ignore_unknown_fields = true },
            );

            instruction.opcode = try std.fmt.parseInt(u8, entry.key_ptr.*, 0);
            cb_prefixed.putAssumeCapacity(instruction.opcode, instruction);
        }

        return .{
            .arena = arena,
            .cb_prefixed = cb_prefixed,
            .unprefixed = unprefixed,
        };
    }

    pub fn deinit(self: *Self) void {
        self.arena.deinit();
    }
};

pub fn extends(comptime Base: type, comptime Derived: type) type {
    const BaseInfo: std.builtin.Type = @typeInfo(Base);
    const DerivedInfo: std.builtin.Type = @typeInfo(Derived);

    if (BaseInfo != .Struct or DerivedInfo != .Struct) {
        @compileError("Base type must be a Struct");
    }
    if (DerivedInfo != .Struct) {
        @compileError("Derived type must be a Struct");
    }
    if (BaseInfo.Struct.is_tuple != DerivedInfo.Struct.is_tuple) {
        @compileError("Tuple and Struct can't merged");
    }

    return @Type(.{
        .Struct = .{
            .layout = .Auto,
            .fields = BaseInfo.Struct.fields ++ DerivedInfo.Struct.fields,
            // .decls = DerivedInfo.Struct.decls,
            .decls = &[0]std.builtin.Type.Declaration{},
            .is_tuple = BaseInfo.Struct.is_tuple,
        },
    });
}

pub fn shallowCopy(source: anytype) @TypeOf(source) {
    const T = @TypeOf(source);
    var copy: T = std.mem.zeroes(T);
    @memcpy(std.mem.asBytes(&copy), std.mem.asBytes(&source));

    return copy;
}

const Operand = struct {
    const Self = @This();

    name: []const u8,
    immediate: bool,
    bytes: u2 = 0,
    value: ?u24 = null,
    increment: bool = false,
    decrement: bool = false,

    pub fn print(self: *const Self, buffer: []u8, sep: bool) ![]u8 {
        var stream = std.io.fixedBufferStream(buffer);
        var writer = stream.writer();

        if (!self.immediate) {
            try writer.print("(", .{});
        }

        if (self.value) |value| {
            if (self.bytes > 0) {
                try writer.print("0x{X}", .{value});
            } else {
                try writer.print("{:}", .{value});
            }
        } else {
            try writer.writeAll(self.name);
        }

        if (self.increment) {
            try writer.writeAll("+");
        } else if (self.decrement) {
            try writer.writeAll("-");
        }

        if (!self.immediate) {
            try writer.print(")", .{});
        }

        if (sep) {
            try writer.writeAll(",");
        }

        return stream.getWritten();
    }
};

const InstructionUnit = struct {
    const Self = @This();
    value: Instruction,
    allocator: Allocator,

    pub fn deinit(self: *Self) void {
        return self.allocator.free(self.value.operands);
    }
};

const Instruction = struct {
    const Self = @This();

    opcode: u8 = 0,
    mnemonic: []const u8,
    bytes: u2,
    cycles: []const u5,
    operands: []const Operand,
    immediate: bool,
    flags: struct {
        Z: [1]u8 = [1]u8{0},
        N: [1]u8 = [1]u8{0},
        H: [1]u8 = [1]u8{0},
        C: [1]u8 = [1]u8{0},
    },
    comment: []const u8 = "",

    pub fn copy(self: *Self, allocator: Allocator) !InstructionUnit {
        var inst = InstructionUnit{
            .value = shallowCopy(self.*),
            .allocator = allocator,
        };

        var operands_copy = try allocator.alloc(Operand, self.operands.len);

        for (self.operands, 0..) |operand, i| {
            @memcpy(std.mem.asBytes(&operands_copy[i]), std.mem.asBytes(&operand));
        }
        inst.value.operands = operands_copy;

        return inst;
    }

    pub fn print(self: *const Self, buffer: []u8) ![]u8 {
        var stream = std.io.fixedBufferStream(buffer);
        var writer = stream.writer();

        try writer.print("{s:<10}", .{self.mnemonic});

        for (self.operands, 0..) |operand, i| {
            var mut_operand = @constCast(&operand);

            const last = i == self.operands.len - 1;

            stream.pos += (try mut_operand.print(buffer[stream.pos..], !last)).len;

            try writer.print(" ", .{});
        }

        return stream.getWritten();
    }
};

const Decoder = struct {
    const Self = @This();

    data: std.io.FixedBufferStream([]const u8),
    opcode_table: OpcodeTable,
    address: usize = 0,

    pub fn init(opcode_table: OpcodeTable, buffer: []const u8) Self {
        return .{
            .data = std.io.fixedBufferStream(buffer),
            .opcode_table = opcode_table,
        };
    }

    pub fn decode(self: *Self, allocator: Allocator) !InstructionUnit {
        const opcode_table = self.opcode_table;

        var reader = self.data.reader();

        var opcode = try reader.readByte();

        var instruction = switch (opcode) {
            OpcodeTable.xCB => blk: {
                opcode = try reader.readByte();
                break :blk opcode_table.cb_prefixed.get(opcode) orelse return error.UnknownOpcode;
            },
            else => opcode_table.unprefixed.get(opcode) orelse return error.UnknownOpcode,
        };

        const instruction_unit: InstructionUnit = try instruction.copy(allocator);

        for (instruction_unit.value.operands) |operand| {
            if (operand.bytes > 0) {
                var buffer: [3]u8 = undefined;

                _ = try reader.readAll(buffer[0..operand.bytes]);

                @constCast(&operand).value = std.mem.readInt(u24, &buffer, .big);
            }
        }

        return instruction_unit;
    }
};

pub fn main() !void {
    var args = std.process.args();
    const program_name = args.next().?;

    print("Endian {}\n", .{builtin.cpu.arch.endian()});
    print("Program Name:{s}\n", .{program_name});

    const gb_filename = args.next() orelse unreachable;
    print("gb file: {s}\n", .{gb_filename});

    var gpa = heap.GeneralPurposeAllocator(.{}){};
    defer {
        const check = gpa.deinit();
        std.debug.print("\nLeaks? {}", .{check == .leak});
    }
    const allocator = gpa.allocator();

    const stats = try fs.cwd().statFile(gb_filename);
    const buffer = try fs.cwd().readFileAlloc(allocator, gb_filename, stats.size);
    defer allocator.free(buffer);

    const cartridge = CartridgeReader.init(buffer);
    var metadata = CartridgeHeader.init(cartridge);

    print("Cartridge name: {s}\n", .{metadata.title});
    print("Cartridge type: {}\n", .{metadata.cartridge_type});
    print("Cartridge size: {}\n", .{std.fmt.fmtIntSizeBin(metadata.romSizeKiB())});

    var opcode_table = try OpcodeTable.init(allocator);
    defer opcode_table.deinit();

    var decoder = Decoder.init(opcode_table, buffer);

    try decoder.data.seekTo(0x201);

    for (0..500) |i| {
        _ = i;
        var inst: InstructionUnit = try decoder.decode(allocator);
        defer inst.deinit();

        var buff: [200]u8 = undefined;

        std.debug.print("\n{s}", .{try inst.value.print(&buff)});
    }

    var cpu = CPU.init();

    // cpu.registers.raw = 0xFFFFFFFFFFFFFFFFFFFFFFFF;
    cpu.registers.byte.A = 0xAB;
    cpu.registers.byte.F = 0xCD;
    cpu.registers.word.PC = @byteSwap(@as(u16, 0xCAFE));

    std.debug.print("\nReg AF: {X:>4}", .{cpu.registers.word.AF});
    std.debug.print("\nReg  A: {X:>4}", .{cpu.registers.byte.A});
    std.debug.print("\nReg  F: {b:>4}", .{cpu.registers.byte.F});

    std.debug.print("\nReg  F: {b:>4}", .{cpu.registers.byte.F});
    std.debug.print("\nReg  Z: {any}", .{cpu.registers.flag});

    var e: Endian = .{ .u4 = .{ .l = 0xAB, .r = 0xCD } };
    std.debug.print("\naddr: {} {} {}", .{ &e.u16, &e.u4.l, &e.u4.r });
    std.debug.assert(e.u4.l == 0xAB);
    std.debug.assert(e.u4.r == 0xCD);
    std.debug.assert(e.u16 == 0xCDAB);

    printLayout(@TypeOf(cpu.registers.word), &cpu.registers.word);
    printLayout(@TypeOf(cpu.registers.byte), &cpu.registers.byte);
    printLayout(@TypeOf(cpu.registers.flag), &cpu.registers.flag);

    const i = &cpu.registers.flag.c;
    _ = i;
    const arr = std.mem.asBytes(&cpu.registers.raw)[0..12];
    std.debug.print("{any}", .{arr.*});

    const multi_array = [_][2]u8{
        [_]u8{ 1, 2 },
        [_]u8{ 3, 4 },
    };

    print("\n{any}", .{multi_array});

    // in 8 bytes: the least signficative value is at the right
    // in 16 bytes: the least significative value is at the left
}

fn printLayout(comptime T: type, obj: *T) void {
    const info = comptime @typeInfo(T);

    std.debug.print("\n\n|{s:^10}|{s:^10}| {s:<14} {s} \n", .{ "Name", "Value", "Addr", "Align" });

    inline for (info.Struct.fields) |field| {
        const value_ptr = &@field(obj, field.name);
        if (field.type == bool) {
            std.debug.print("|{s:^10}|{:<10}| {<14} - {}\n", .{ field.name, value_ptr.*, value_ptr, field.alignment });
        } else {
            const value = if (field.type == u16) @byteSwap(value_ptr.*) else value_ptr.*;
            std.debug.print("|{s:^10}|{X:<10}| {<14} - {}\n", .{ field.name, value, value_ptr, field.alignment });
        }
    }
}

// AF	A	-	Accumulator & Flags
// BC	B	C	BC
// DE	D	E	DE
// HL	H	L	HL
// SP	-	-	Stack Pointer
// PC	-	-	Program Counter/Pointer

const Endian = packed union {
    u16: u16,
    u4: packed struct { l: u8, r: u8 },
};

const Registers = packed union {
    raw: u96,
    word: packed struct(u96) {
        AF: u16,
        BC: u16,
        DE: u16,
        HL: u16,
        SP: u16,
        PC: u16,
    },
    byte: packed struct(u96) {
        A: u8,
        F: u8,
        B: u8,
        C: u8,
        D: u8,
        E: u8,
        H: u8,
        L: u8,
        SP_l: u8,
        SP_r: u8,
        PC_l: u8,
        PC_r: u8,
    },
    flag: packed struct {
        @"pad:A": u8,
        @"F.0": u1,
        @"F.1": u1,
        @"F.2": u1,
        @"F.3": u1,
        /// Carry flag
        c: u1,
        /// substraction flag (BCD)
        h: u1,
        /// Half Carry flag (BCD)
        n: u1,
        /// zero flag
        z: u1,
    },
};

const CPU = struct {
    const Self = @This();

    pub const clock_frequency = 4194304;

    registers: Registers = .{
        .word = .{
            .AF = 0,
            .BC = 0,
            .DE = 0,
            .HL = 0,
            .SP = 0,
            .PC = 0,
        },
    },

    pub fn init() Self {
        std.debug.print("\nRegister size: {} bits", .{@bitSizeOf(Registers)});
        return .{ .registers = .{ .raw = 0 } };
    }
};
