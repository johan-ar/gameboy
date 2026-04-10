pub const IO = extern struct {
    // - Sound Channel 1 -- Pulse with period sweep
    /// Channel 1 sweep
    /// `FF10`
    NR10: u8,

    /// Channel 1 length timer & duty cycle
    /// `FF11`
    NR11: u8,

    /// Channel 1 volume & envelope
    /// `FF12`
    NR12: u8,

    /// Channel 1 period low [write-only]
    /// `FF13`
    NR13: u8,

    /// Channel 1 period high & control
    /// `FF14`
    NR14: u8,

    @"pad FF15": u8,

    // - Sound Channel 2 -- Pulse with period sweep
    /// Channel 2 length timer & duty cycle
    /// `FF16`
    NR21: u8,

    /// Channel 2 volume & envelope
    /// `FF17`
    NR22: u8,

    /// Channel 2 period low [write-only]
    /// `FF18`
    NR23: u8,

    /// Channel 2 period high & control
    /// `FF19`
    NR24: u8,

    // Sound Channel 3 -- Wave output

    /// Channel 3 DAC enable
    /// `FF1A`
    NR30: u8,

    /// Channel 3 length timer [write-only]
    /// `FF1B`
    NR31: u8,

    /// Channel 3 output level
    /// `FF1C`
    NR32: u8,

    /// Channel 3 period low [write-low]
    /// `FF1D`
    NR33: u8,

    /// Channel 3 period high & control
    /// `FF1E`
    NR34: u8,

    @"pad FF1F": u8,

    // Sound Channel 4 -- Noise
    /// Channel 4 length timer [write-only]
    /// `FF20`
    NR41: u8,

    /// Channel 3 volume & envelope
    /// `FF21`
    NR42: u8,

    /// Channel 4 frequency & randomness
    /// `FF22`
    NR43: u8,

    /// Channel 4 control
    /// `FF23`
    NR44: u8,

    // Global control registers
    /// Master volume & VIN panning
    /// `FF24`
    NR50: u8,
    /// Sound panning
    /// `FF25`
    NR51: u8,
    /// Audio master control
    /// `FF26`
    NR52: u8,

    @"pad FF27..FF2F": [9]u8,

    /// Wave Pattern RAM
    /// `[FF30..FF3F]`
    wave_pattern: [16]u8,
};
