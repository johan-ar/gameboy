pub const IO = packed union {
    const Buttons = packed struct(u8) {
        A: bool,
        B: bool,
        select: bool,
        start: bool,
        @"pad 4": u1,
        pressed: bool,
        @"pad 6..7": u2,
    };

    const DPad = packed struct(u8) {
        right: bool,
        left: bool,
        up: bool,
        down: bool,
        pressed: bool,
        @"pad 5..7": u3,
    };

    buttons: Buttons,
    dpad: DPad,
};
