const std = @import("std");
const joypad = @import("./joypad.zig");
const serial = @import("./serial.zig");
const timer = @import("./timer.zig");
const audio = @import("./audio.zig");
const video = @import("./video.zig");
const cpu = @import("./cpu/cpu.zig");

const @"16K": usize = 0x4000;
const @"8K": usize = 0x2000;
const @"4K": usize = 0x1000;
const @"7.5K": usize = 0x1e00;

const MemoryMap = @This();

data: extern struct {
    const Self = @This();

    /// `[0000..3FFF]`
    rom_0: [@"16K"]u8,

    /// `[4000..7FFF]`
    rom_n: [@"16K"]u8,

    /// [CGB Mode] Switcheable bank 0/1
    /// `[8000..9FFF]`
    vram: [@"8K"]u8,

    /// External switcheable RAM 0~3
    /// `[A000..BFFF]`
    ram: [@"8K"]u8,

    /// Internal Work RAM
    wram_0: [@"4K"]u8,

    /// Internal Work RAM
    /// [CGB Mode Only] Switcheable 1~7
    wram_n: [@"4K"]u8,

    echo_ram: [@"7.5K"]u8,

    /// Object Attribute Memory
    /// `[FE00..FE9F]`
    oam: [40]video.SpriteAttr,
    @"pad FEA0..FEFF": [96]u8,

    /// `[FF00..FF70]`
    io: IO,

    /// `[FF80..FFFF]`
    high_ram: [127]u8,

    /// `FFFF`
    IE: cpu.InterruptEnable,
},

const IO = extern struct {
    /// `FF00`
    joypad: joypad.IO,

    /// `[FF01..FF02]`
    serial: serial.IO,

    @"pad FF03": u8,

    /// `[FF04..FF07]`
    timer: timer.IO,

    @"pad FF08..FF09": [2]u8,

    /// `[FF10..FF26]`
    audio: audio.IO,

    /// `[FF40..FF4B]`
    lcd: video.LCD,

    @"pad FF4C..FF4E": [3]u8,

    /// `FF4F`
    vram_select: u8,

    /// `FF50`
    disable_boot_rom: u8,

    /// `[FF51..FF55]`
    vram_dma: [5]u8,

    @"pad FF56..FF67": [18]u8,

    /// `[FF68..FF6B]`
    bg_obj_palettes: [4]u8,

    @"pad FF6C..FF6F": [4]u8,

    /// `FF70`
    wram_select: u8,

    @"pad FF71..FF7F": [15]u8,
};

pub fn init() MemoryMap {
    return std.mem.zeroes(MemoryMap);
}

pub fn read(self: *MemoryMap, addr: u16) u8 {
    return std.mem.asBytes(self.data)[addr];
}

pub fn write(self: *MemoryMap, addr: u16, value: u8) void {
    std.mem.asBytes(self.data)[addr] = value;
}

pub const IOAddr: u16 = 0xFF00;
