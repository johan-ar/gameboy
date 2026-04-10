pub const IO = packed struct {
    /// Serial transfer data
    /// `FF01`
    SB: u8,
    /// Serial transfer control
    /// `FF02`
    SC: packed struct {
        clock_select: enum(u1) {
            Slave,
            Master,
        },
        /// [CGB Mode only]
        clock_speed: enum(u1) {
            Single,
            Double,
        },
        @"pad 2..6": u5,
        transfering: bool,
    },
};
