const std = @import("std");

const header_start = 0x100;
const header_end = 0x14F;
const header_len = (header_end - header_start) + 1;

const Reader = struct {
    const Self = @This();

    pub const endian = .Big;

    bytes: []const u8,

    pub fn init(bytes: []const u8) Self {
        return .{ .bytes = bytes };
    }

    pub fn slice(self: *const Self, start_addr: usize, end_addr: usize) []const u8 {
        std.debug.assert(end_addr < self.bytes.len);
        return self.bytes[start_addr..end_addr];
    }

    pub fn readRange(self: *const Self, start_addr: usize, comptime len: usize) [len]u8 {
        std.debug.assert(start_addr + len < self.bytes.len);
        const array = self.bytes[start_addr..][0..len];

        std.debug.assert(array.len == len);

        return array.*;
    }

    pub fn readInt(self: *const Self, comptime Int: type, addr: usize) Int {
        const size = @sizeOf(Int);
        const end = addr + size;
        const sub_slice = self.bytes[addr..end];

        std.debug.assert(sub_slice.len == size);

        return std.mem.readIntSlice(Int, sub_slice, endian);
    }

    pub fn readByte(self: *const Self, addr: usize) u8 {
        return self.bytes[addr];
    }
};

pub const Header = struct {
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

    /// `[134..142]` (cartridge title) (0x143 is shared with the cgb flag)
    title: [15]u8,
    /// `143` (cgb flag)
    cgb: u8,
    /// `[144..145]` (new licensee code)
    new_licensee_code: u16,
    /// `146` (sgb `flag)
    sgb: u16,
    /// `147` (cartridge type)
    cartridge_type: Type,
    /// `148` (ROM size)
    rom_size: u8,
    /// `149` (RAM size)
    ram_size: u8,
    /// `14A` (destination code)
    destination_code: u8,
    /// `14B` (old licensee code)
    old_licensee_code: u8,
    /// `14C` (mask rom version)
    mask_rom_version: u8,
    /// `14D` (header checksum)
    header_checksum: u8,
    /// `[14E..0x14]` (global checksum)
    global_checksum: u16,

    pub fn init(cartridge: Reader) Header {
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

    pub fn romSizeKiB(self: Header) u64 {
        return 32 * std.math.shl(u64, 1, self.rom_size);
    }

    pub fn ramSizeKiB(self: Header) u64 {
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
