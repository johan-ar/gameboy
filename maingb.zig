const std = @import("std");
const print = std.debug.print;
const assert = std.debug.assert;
const fs = std.fs;
const heap = std.heap;
const json = std.json;
const builtin = @import("builtin");
const Allocator = std.mem.Allocator;
const trait = std.meta.trait;

const Cartridge = @import("./cartridge.zig");
const Cpu = @import("./cpu/cpu.zig");
const MemoryMap = @import("./memory_map.zig");

test {
    _ = @import("./cpu/op.zig");
    _ = @import("./cpu/cpu.zig");
    _ = @import("./utils.zig");
    _ = @import("./comptime_enum_map.zig");
}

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
    var buffer = try fs.cwd().readFileAlloc(allocator, gb_filename, stats.size);
    defer allocator.free(buffer);

    var cartridge = Cartridge.Reader.init(buffer);
    var metadata = Cartridge.Header.init(cartridge);
    var cpu = Cpu.init();
    _ = cpu;
    var mm = MemoryMap.init();
    _ = mm;

    print("Cartridge name: {s}\n", .{metadata.title});
    print("Cartridge type: {}\n", .{metadata.cartridge_type});
    print("Cartridge size: {}\n", .{std.fmt.fmtIntSizeBin(metadata.romSizeKiB())});
}
