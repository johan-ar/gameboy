pub const IO = packed struct {
    /// Divider register
    /// `FF04`
    DIV: u8,
    // Timer counter
    /// `FF05`
    TIMA: u8,
    /// Timer modulo
    /// `FF06`
    TMA: u8,
    /// Timer control
    /// `FF07`
    TAC: packed struct(u8) {
        speed: enum(u2) {
            @"4096 Hz" = 0,
            @"262144 Hz" = 1,
            @"65536 Hz" = 2,
            @"16384 Hz" = 3,
        },
        enable: bool,
        @"pad 3": u1,
        @"pad 4": u1,
        @"pad 5": u1,
        @"pad 6": u1,
        @"pad 7": u1,
    },
};
