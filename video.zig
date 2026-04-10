pub const SpriteAttr = packed struct {
    const Flags = packed struct {
        cgb_palette: enum(u3) {
            OBP0 = 0,
            OBP1 = 1,
            OBP2 = 2,
            OBP3 = 3,
            OBP4 = 4,
            OBP5 = 5,
            OBP6 = 6,
            OBP7 = 7,
        },
        /// [CGB Mode Only] Fetch Tile from VRAM Bank `0` or `1`
        vram_bank: u1,
        /// [Non CGB Mode]
        dmg_palette: enum(u1) {
            /// Sprite Palette 0
            OBP0 = 0,
            /// Sprite Palette 1
            OBP1 = 1,
        },
        x_flip: bool,
        y_flip: bool,
        priority: u1,
    };
    y: u8,
    x: u8,
    tile_index: u8,
    flags: Flags,
};

// FF40 .. FF4B

pub const LCD = extern struct {
    /// `FF40`
    lcd_control: LCDControl,

    /// `FF41`
    status: LCDStatus,

    /// Background viewport Y
    /// `FF42`
    SCY: u8,

    /// Background viewport X
    /// `FF43`
    SCX: u8,

    /// LY: LCD Y Coordinate [Write-Only]
    /// `FF44`
    LY: u8,

    /// LYC: LY compare
    /// `FF45`
    LYC: u8,

    @"pad FF46": u8,

    /// DMG Palletes
    /// `FF47`
    BGP: DMGPalette,

    /// Sprite palette 0
    /// `FF48`
    OBP0: DMGPalette,

    /// Sprite palette 1
    /// `FF49`
    OBP1: DMGPalette,

    /// Window position X
    /// `FF4A`
    WY: u8,

    /// Window position X
    /// `FF4B`
    WX: u8,
};

pub const LCDStatus = packed struct(u8) {
    ppu_mode: enum(u2) { HBlank, VBlank, OAMScan, Drawing },
    @"LYC == LY": bool,
    irq_hblank: bool,
    irq_vblank: bool,
    irq_oam_scan: bool,
    irq_LYC: bool,
    @"pad 7": u1,
};

pub const DMGPalette = packed struct {
    const Color = enum(u2) { White, Light, Dark, Black };

    id_0: Color,
    id_1: Color,
    id_2: Color,
    id_3: Color,
};

pub const LCDControl = packed struct {
    bg_win_enable: bool,
    sprite_enable: bool,
    sprite_size: enum(u1) { @"8x8", @"8x16" },
    bg_tile_map_area: enum(u1) { @"9800..9BFF", @"9C00..9FFF" },
    bg_win_tile_data_area: enum(u1) { @"8800..97FF", @"8000..8FFF" },
    win_enable: bool,
    win_tile_map_area: enum(u1) { @"9800..9BFF", @"9C000..9FFF" },
    lcd_ppu_enable: bool,
};
