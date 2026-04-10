# gameboy

Game Boy emulator written in Zig. Work in progress.

## Components implemented

| Component | File | Status |
|-----------|------|--------|
| CPU (Sharp LR35902) | `cpu/cpu.zig` | Registers, flags, basic R/W |
| Instruction set | `cpu/op.zig`, `cpu/op_impl.zig` | In progress |
| Memory map | `memory_map.zig` | Full address space layout |
| Cartridge reader | `cartridge.zig` | Header parsing |
| Video / LCD | `video.zig` | Sprite attrs, LCD registers |
| Audio | `audio.zig` | IO registers |
| Timer | `timer.zig` | IO registers |
| Joypad | `joypad.zig` | IO registers |
| Serial | `serial.zig` | IO registers |

The memory map mirrors the hardware exactly (`[0000..FFFF]`) using packed structs, including ROM banks, VRAM, OAM, I/O registers, HRAM, and the interrupt enable register.

## Requirements

- [Zig](https://ziglang.org/download/) 0.12 or later

## Build

```bash
zig build
```

## Run

```bash
zig build run -- path/to/game.gb
```

Example with the included ROMs:

```bash
zig build run -- "snake.gb"
zig build run -- "porklike.gb"
```

## Test

```bash
zig build test
```

Tests cover CPU flag operations, register read/write, and utility functions.

## Project structure

```
gameboy/
├── main.zig              # CLI entry point (cartridge info)
├── maingb.zig            # Emulator entry point
├── memory_map.zig        # Full GB memory map (packed extern struct)
├── cartridge.zig         # ROM header parsing
├── video.zig             # LCD, sprites, palettes
├── audio.zig             # APU I/O registers
├── timer.zig             # Timer I/O registers
├── joypad.zig            # Joypad I/O
├── serial.zig            # Serial I/O
├── utils.zig             # Shared utilities
├── comptime_enum_map.zig # Comptime enum→value mapping helper
├── cpu/
│   ├── cpu.zig           # CPU struct, registers, flags
│   ├── op.zig            # Opcode definitions
│   ├── op_impl.zig       # Opcode implementations
│   └── arg.zig           # Instruction argument types
├── gbtools/              # Debug tooling (Svelte web app)
└── gbui/                 # Emulator UI
```

## CPU registers

The CPU implements the Sharp LR35902 (4.194304 MHz) with 8-bit and 16-bit register access via packed unions:

| 8-bit | 16-bit pair |
|-------|-------------|
| A, F  | AF |
| B, C  | BC |
| D, E  | DE |
| H, L  | HL |
| —     | SP |
| —     | PC |

Flags in register F: **Z** (zero), **N** (subtraction), **H** (half carry), **C** (carry).

## Memory map

```
[0000..3FFF]  ROM Bank 0
[4000..7FFF]  ROM Bank N (switcheable)
[8000..9FFF]  VRAM
[A000..BFFF]  External RAM
[C000..CFFF]  WRAM Bank 0
[D000..DFFF]  WRAM Bank N
[E000..FDFF]  Echo RAM
[FE00..FE9F]  OAM (40 sprites)
[FF00..FF70]  I/O Registers
[FF80..FFFE]  HRAM
[FFFF]        Interrupt Enable
```
