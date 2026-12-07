const c = @import("c");

pub const Event = union(enum) {
    quit,
    key_down: KeyEvent,
    key_up: KeyEvent,
    mouse_motion: MouseMotion,
    mouse_button_down: MouseButtonEvent,
    mouse_button_up: MouseButtonEvent,
    mouse_wheel: MouseWheel,
    text_input: TextInput,
    window_shown,
    window_hidden,
    window_exposed,
    window_moved: WindowPos,
    window_resized: WindowSize,
    window_pixel_size_changed: WindowSize,
    window_minimized,
    window_maximized,
    window_restored,
    window_mouse_enter,
    window_mouse_leave,
    window_focus_gained,
    window_focus_lost,
    window_close_requested,
    unknown,
};

pub const KeyEvent = struct {
    key: Key,
    scancode: Scancode,
    repeat: bool,
    mod: KeyMods,
};

pub const MouseMotion = struct {
    x: f32,
    y: f32,
    dx: f32,
    dy: f32,
    state: MouseState,
};

pub const MouseButtonEvent = struct {
    button: MouseButton,
    clicks: u8,
    x: f32,
    y: f32,
};

pub const MouseButton = enum(u8) {
    left = c.SDL_BUTTON_LEFT,
    middle = c.SDL_BUTTON_MIDDLE,
    right = c.SDL_BUTTON_RIGHT,
    x1 = c.SDL_BUTTON_X1,
    x2 = c.SDL_BUTTON_X2,
    _,
};

pub const MouseWheel = struct {
    /// Amount scrolled horizontally, positive to the right
    dx: f32,
    /// Amount scrolled vertically, positive to the bottom
    dy: f32,
    /// Integer amount scrolled horizontally, positive to the right
    dxi: i32,
    /// Integer amount scrolled vertically, positive to the bottom
    dyi: i32,
    /// Mouse x position relative to the window
    x: f32,
    /// Mouse y position relative to the window
    y: f32,
    flipped: bool,
};

pub const TextInput = struct {
    /// UTF-8 text, pointer is valid during dispatch.
    text: [*:0]const u8,
};

pub const WindowSize = struct { width: u32, height: u32 };
pub const WindowPos = struct { x: i32, y: i32 };

pub const MouseState = struct {
    left: bool = false,
    middle: bool = false,
    right: bool = false,
    x1: bool = false,
    x2: bool = false,

    pub fn fromSdl(mask: c.SDL_MouseButtonFlags) MouseState {
        return .{
            .left = (mask & c.SDL_BUTTON_LMASK) != 0,
            .middle = (mask & c.SDL_BUTTON_MMASK) != 0,
            .right = (mask & c.SDL_BUTTON_RMASK) != 0,
            .x1 = (mask & c.SDL_BUTTON_X1MASK) != 0,
            .x2 = (mask & c.SDL_BUTTON_X2MASK) != 0,
        };
    }
};

pub const KeyMods = struct {
    shift: bool = false,
    ctrl: bool = false,
    alt: bool = false,
    gui: bool = false,
    num: bool = false,
    caps: bool = false,
    mode: bool = false,
    scroll: bool = false,
    left_shift: bool = false,
    right_shift: bool = false,
    left_ctrl: bool = false,
    right_ctrl: bool = false,
    left_alt: bool = false,
    right_alt: bool = false,
    left_gui: bool = false,
    right_gui: bool = false,

    pub fn fromSdl(mod: c.SDL_Keymod) KeyMods {
        return .{
            .shift = (mod & c.SDL_KMOD_SHIFT) != 0,
            .ctrl = (mod & c.SDL_KMOD_CTRL) != 0,
            .alt = (mod & c.SDL_KMOD_ALT) != 0,
            .gui = (mod & c.SDL_KMOD_GUI) != 0,
            .num = (mod & c.SDL_KMOD_NUM) != 0,
            .caps = (mod & c.SDL_KMOD_CAPS) != 0,
            .mode = (mod & c.SDL_KMOD_MODE) != 0,
            .scroll = (mod & c.SDL_KMOD_SCROLL) != 0,
            .left_shift = (mod & c.SDL_KMOD_LSHIFT) != 0,
            .right_shift = (mod & c.SDL_KMOD_RSHIFT) != 0,
            .left_ctrl = (mod & c.SDL_KMOD_LCTRL) != 0,
            .right_ctrl = (mod & c.SDL_KMOD_RCTRL) != 0,
            .left_alt = (mod & c.SDL_KMOD_LALT) != 0,
            .right_alt = (mod & c.SDL_KMOD_RALT) != 0,
            .left_gui = (mod & c.SDL_KMOD_LGUI) != 0,
            .right_gui = (mod & c.SDL_KMOD_RGUI) != 0,
        };
    }
};

pub const Scancode = enum(u32) {
    unknown = c.SDL_SCANCODE_UNKNOWN,

    a = c.SDL_SCANCODE_A,
    b = c.SDL_SCANCODE_B,
    c = c.SDL_SCANCODE_C,
    d = c.SDL_SCANCODE_D,
    e = c.SDL_SCANCODE_E,
    f = c.SDL_SCANCODE_F,
    g = c.SDL_SCANCODE_G,
    h = c.SDL_SCANCODE_H,
    i = c.SDL_SCANCODE_I,
    j = c.SDL_SCANCODE_J,
    k = c.SDL_SCANCODE_K,
    l = c.SDL_SCANCODE_L,
    m = c.SDL_SCANCODE_M,
    n = c.SDL_SCANCODE_N,
    o = c.SDL_SCANCODE_O,
    p = c.SDL_SCANCODE_P,
    q = c.SDL_SCANCODE_Q,
    r = c.SDL_SCANCODE_R,
    s = c.SDL_SCANCODE_S,
    t = c.SDL_SCANCODE_T,
    u = c.SDL_SCANCODE_U,
    v = c.SDL_SCANCODE_V,
    w = c.SDL_SCANCODE_W,
    x = c.SDL_SCANCODE_X,
    y = c.SDL_SCANCODE_Y,
    z = c.SDL_SCANCODE_Z,

    @"1" = c.SDL_SCANCODE_1,
    @"2" = c.SDL_SCANCODE_2,
    @"3" = c.SDL_SCANCODE_3,
    @"4" = c.SDL_SCANCODE_4,
    @"5" = c.SDL_SCANCODE_5,
    @"6" = c.SDL_SCANCODE_6,
    @"7" = c.SDL_SCANCODE_7,
    @"8" = c.SDL_SCANCODE_8,
    @"9" = c.SDL_SCANCODE_9,
    @"0" = c.SDL_SCANCODE_0,

    @"return" = c.SDL_SCANCODE_RETURN,
    escape = c.SDL_SCANCODE_ESCAPE,
    backspace = c.SDL_SCANCODE_BACKSPACE,
    tab = c.SDL_SCANCODE_TAB,
    space = c.SDL_SCANCODE_SPACE,

    minus = c.SDL_SCANCODE_MINUS,
    equals = c.SDL_SCANCODE_EQUALS,
    left_bracket = c.SDL_SCANCODE_LEFTBRACKET,
    right_bracket = c.SDL_SCANCODE_RIGHTBRACKET,
    backslash = c.SDL_SCANCODE_BACKSLASH,
    nonus_hash = c.SDL_SCANCODE_NONUSHASH,
    semicolon = c.SDL_SCANCODE_SEMICOLON,
    apostrophe = c.SDL_SCANCODE_APOSTROPHE,
    grave = c.SDL_SCANCODE_GRAVE,
    comma = c.SDL_SCANCODE_COMMA,
    period = c.SDL_SCANCODE_PERIOD,
    slash = c.SDL_SCANCODE_SLASH,
    caps_lock = c.SDL_SCANCODE_CAPSLOCK,

    f1 = c.SDL_SCANCODE_F1,
    f2 = c.SDL_SCANCODE_F2,
    f3 = c.SDL_SCANCODE_F3,
    f4 = c.SDL_SCANCODE_F4,
    f5 = c.SDL_SCANCODE_F5,
    f6 = c.SDL_SCANCODE_F6,
    f7 = c.SDL_SCANCODE_F7,
    f8 = c.SDL_SCANCODE_F8,
    f9 = c.SDL_SCANCODE_F9,
    f10 = c.SDL_SCANCODE_F10,
    f11 = c.SDL_SCANCODE_F11,
    f12 = c.SDL_SCANCODE_F12,

    print_screen = c.SDL_SCANCODE_PRINTSCREEN,
    scroll_lock = c.SDL_SCANCODE_SCROLLLOCK,
    pause = c.SDL_SCANCODE_PAUSE,
    insert = c.SDL_SCANCODE_INSERT,
    home = c.SDL_SCANCODE_HOME,
    page_up = c.SDL_SCANCODE_PAGEUP,
    delete = c.SDL_SCANCODE_DELETE,
    end = c.SDL_SCANCODE_END,
    page_down = c.SDL_SCANCODE_PAGEDOWN,
    right = c.SDL_SCANCODE_RIGHT,
    left = c.SDL_SCANCODE_LEFT,
    down = c.SDL_SCANCODE_DOWN,
    up = c.SDL_SCANCODE_UP,

    num_lock_clear = c.SDL_SCANCODE_NUMLOCKCLEAR,
    kp_divide = c.SDL_SCANCODE_KP_DIVIDE,
    kp_multiply = c.SDL_SCANCODE_KP_MULTIPLY,
    kp_minus = c.SDL_SCANCODE_KP_MINUS,
    kp_plus = c.SDL_SCANCODE_KP_PLUS,
    kp_enter = c.SDL_SCANCODE_KP_ENTER,
    kp_1 = c.SDL_SCANCODE_KP_1,
    kp_2 = c.SDL_SCANCODE_KP_2,
    kp_3 = c.SDL_SCANCODE_KP_3,
    kp_4 = c.SDL_SCANCODE_KP_4,
    kp_5 = c.SDL_SCANCODE_KP_5,
    kp_6 = c.SDL_SCANCODE_KP_6,
    kp_7 = c.SDL_SCANCODE_KP_7,
    kp_8 = c.SDL_SCANCODE_KP_8,
    kp_9 = c.SDL_SCANCODE_KP_9,
    kp_0 = c.SDL_SCANCODE_KP_0,
    kp_period = c.SDL_SCANCODE_KP_PERIOD,

    nonus_backslash = c.SDL_SCANCODE_NONUSBACKSLASH,
    application = c.SDL_SCANCODE_APPLICATION,
    power = c.SDL_SCANCODE_POWER,
    kp_equals = c.SDL_SCANCODE_KP_EQUALS,
    f13 = c.SDL_SCANCODE_F13,
    f14 = c.SDL_SCANCODE_F14,
    f15 = c.SDL_SCANCODE_F15,
    f16 = c.SDL_SCANCODE_F16,
    f17 = c.SDL_SCANCODE_F17,
    f18 = c.SDL_SCANCODE_F18,
    f19 = c.SDL_SCANCODE_F19,
    f20 = c.SDL_SCANCODE_F20,
    f21 = c.SDL_SCANCODE_F21,
    f22 = c.SDL_SCANCODE_F22,
    f23 = c.SDL_SCANCODE_F23,
    f24 = c.SDL_SCANCODE_F24,

    left_ctrl = c.SDL_SCANCODE_LCTRL,
    left_shift = c.SDL_SCANCODE_LSHIFT,
    left_alt = c.SDL_SCANCODE_LALT,
    left_gui = c.SDL_SCANCODE_LGUI,
    right_ctrl = c.SDL_SCANCODE_RCTRL,
    right_shift = c.SDL_SCANCODE_RSHIFT,
    right_alt = c.SDL_SCANCODE_RALT,
    right_gui = c.SDL_SCANCODE_RGUI,

    _,
};

pub const Key = enum(u32) {
    unknown = c.SDLK_UNKNOWN,

    @"return" = c.SDLK_RETURN,
    escape = c.SDLK_ESCAPE,
    backspace = c.SDLK_BACKSPACE,
    tab = c.SDLK_TAB,
    space = c.SDLK_SPACE,
    exclaim = c.SDLK_EXCLAIM,
    dblapostrophe = c.SDLK_DBLAPOSTROPHE,
    hash = c.SDLK_HASH,
    dollar = c.SDLK_DOLLAR,
    percent = c.SDLK_PERCENT,
    ampersand = c.SDLK_AMPERSAND,
    apostrophe = c.SDLK_APOSTROPHE,
    left_paren = c.SDLK_LEFTPAREN,
    right_paren = c.SDLK_RIGHTPAREN,
    asterisk = c.SDLK_ASTERISK,
    plus = c.SDLK_PLUS,
    comma = c.SDLK_COMMA,
    minus = c.SDLK_MINUS,
    period = c.SDLK_PERIOD,
    slash = c.SDLK_SLASH,

    @"0" = c.SDLK_0,
    @"1" = c.SDLK_1,
    @"2" = c.SDLK_2,
    @"3" = c.SDLK_3,
    @"4" = c.SDLK_4,
    @"5" = c.SDLK_5,
    @"6" = c.SDLK_6,
    @"7" = c.SDLK_7,
    @"8" = c.SDLK_8,
    @"9" = c.SDLK_9,

    colon = c.SDLK_COLON,
    semicolon = c.SDLK_SEMICOLON,
    less = c.SDLK_LESS,
    equals = c.SDLK_EQUALS,
    greater = c.SDLK_GREATER,
    question = c.SDLK_QUESTION,
    at = c.SDLK_AT,

    left_bracket = c.SDLK_LEFTBRACKET,
    backslash = c.SDLK_BACKSLASH,
    right_bracket = c.SDLK_RIGHTBRACKET,
    caret = c.SDLK_CARET,
    underscore = c.SDLK_UNDERSCORE,
    grave = c.SDLK_GRAVE,

    a = c.SDLK_A,
    b = c.SDLK_B,
    c = c.SDLK_C,
    d = c.SDLK_D,
    e = c.SDLK_E,
    f = c.SDLK_F,
    g = c.SDLK_G,
    h = c.SDLK_H,
    i = c.SDLK_I,
    j = c.SDLK_J,
    k = c.SDLK_K,
    l = c.SDLK_L,
    m = c.SDLK_M,
    n = c.SDLK_N,
    o = c.SDLK_O,
    p = c.SDLK_P,
    q = c.SDLK_Q,
    r = c.SDLK_R,
    s = c.SDLK_S,
    t = c.SDLK_T,
    u = c.SDLK_U,
    v = c.SDLK_V,
    w = c.SDLK_W,
    x = c.SDLK_X,
    y = c.SDLK_Y,
    z = c.SDLK_Z,

    caps_lock = c.SDLK_CAPSLOCK,

    f1 = c.SDLK_F1,
    f2 = c.SDLK_F2,
    f3 = c.SDLK_F3,
    f4 = c.SDLK_F4,
    f5 = c.SDLK_F5,
    f6 = c.SDLK_F6,
    f7 = c.SDLK_F7,
    f8 = c.SDLK_F8,
    f9 = c.SDLK_F9,
    f10 = c.SDLK_F10,
    f11 = c.SDLK_F11,
    f12 = c.SDLK_F12,

    print_screen = c.SDLK_PRINTSCREEN,
    scroll_lock = c.SDLK_SCROLLLOCK,
    pause = c.SDLK_PAUSE,
    insert = c.SDLK_INSERT,
    home = c.SDLK_HOME,
    page_up = c.SDLK_PAGEUP,
    delete = c.SDLK_DELETE,
    end = c.SDLK_END,
    page_down = c.SDLK_PAGEDOWN,
    right = c.SDLK_RIGHT,
    left = c.SDLK_LEFT,
    down = c.SDLK_DOWN,
    up = c.SDLK_UP,

    num_lock_clear = c.SDLK_NUMLOCKCLEAR,
    kp_divide = c.SDLK_KP_DIVIDE,
    kp_multiply = c.SDLK_KP_MULTIPLY,
    kp_minus = c.SDLK_KP_MINUS,
    kp_plus = c.SDLK_KP_PLUS,
    kp_enter = c.SDLK_KP_ENTER,
    kp_1 = c.SDLK_KP_1,
    kp_2 = c.SDLK_KP_2,
    kp_3 = c.SDLK_KP_3,
    kp_4 = c.SDLK_KP_4,
    kp_5 = c.SDLK_KP_5,
    kp_6 = c.SDLK_KP_6,
    kp_7 = c.SDLK_KP_7,
    kp_8 = c.SDLK_KP_8,
    kp_9 = c.SDLK_KP_9,
    kp_0 = c.SDLK_KP_0,
    kp_period = c.SDLK_KP_PERIOD,

    application = c.SDLK_APPLICATION,
    power = c.SDLK_POWER,
    kp_equals = c.SDLK_KP_EQUALS,
    f13 = c.SDLK_F13,
    f14 = c.SDLK_F14,
    f15 = c.SDLK_F15,
    f16 = c.SDLK_F16,
    f17 = c.SDLK_F17,
    f18 = c.SDLK_F18,
    f19 = c.SDLK_F19,
    f20 = c.SDLK_F20,
    f21 = c.SDLK_F21,
    f22 = c.SDLK_F22,
    f23 = c.SDLK_F23,
    f24 = c.SDLK_F24,

    left_ctrl = c.SDLK_LCTRL,
    left_shift = c.SDLK_LSHIFT,
    left_alt = c.SDLK_LALT,
    left_gui = c.SDLK_LGUI,
    right_ctrl = c.SDLK_RCTRL,
    right_shift = c.SDLK_RSHIFT,
    right_alt = c.SDLK_RALT,
    right_gui = c.SDLK_RGUI,

    _,
};

pub fn fromSdl(ev: c.SDL_Event) Event {
    return switch (ev.type) {
        c.SDL_EVENT_QUIT => .quit,

        c.SDL_EVENT_KEY_DOWN => .{ .key_down = mapKeyboardEvent(ev.key) },
        c.SDL_EVENT_KEY_UP => .{ .key_up = mapKeyboardEvent(ev.key) },

        c.SDL_EVENT_MOUSE_MOTION => .{ .mouse_motion = .{
            .x = ev.motion.x,
            .y = ev.motion.y,
            .dx = ev.motion.xrel,
            .dy = ev.motion.yrel,
            .state = .fromSdl(ev.motion.state),
        } },

        c.SDL_EVENT_MOUSE_BUTTON_DOWN => .{ .mouse_button_down = mapMouseButtonEvent(ev.button) },
        c.SDL_EVENT_MOUSE_BUTTON_UP => .{ .mouse_button_up = mapMouseButtonEvent(ev.button) },

        c.SDL_EVENT_MOUSE_WHEEL => .{ .mouse_wheel = .{
            .dx = ev.wheel.x,
            .dy = ev.wheel.y,
            .dxi = ev.wheel.integer_x,
            .dyi = ev.wheel.integer_y,
            .x = ev.wheel.mouse_x,
            .y = ev.wheel.mouse_y,
            .flipped = ev.wheel.direction == c.SDL_MOUSEWHEEL_FLIPPED,
        } },

        c.SDL_EVENT_TEXT_INPUT => .{ .text_input = .{ .text = ev.text.text } },

        c.SDL_EVENT_WINDOW_SHOWN => .window_shown,
        c.SDL_EVENT_WINDOW_HIDDEN => .window_hidden,
        c.SDL_EVENT_WINDOW_EXPOSED => .window_exposed,
        c.SDL_EVENT_WINDOW_MOVED => .{ .window_moved = .{ .x = ev.window.data1, .y = ev.window.data2 } },
        c.SDL_EVENT_WINDOW_RESIZED => .{ .window_resized = mapWindowSize(ev.window) },
        c.SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED => .{ .window_pixel_size_changed = mapWindowSize(ev.window) },
        c.SDL_EVENT_WINDOW_MINIMIZED => .window_minimized,
        c.SDL_EVENT_WINDOW_MAXIMIZED => .window_maximized,
        c.SDL_EVENT_WINDOW_RESTORED => .window_restored,
        c.SDL_EVENT_WINDOW_MOUSE_ENTER => .window_mouse_enter,
        c.SDL_EVENT_WINDOW_MOUSE_LEAVE => .window_mouse_leave,
        c.SDL_EVENT_WINDOW_FOCUS_GAINED => .window_focus_gained,
        c.SDL_EVENT_WINDOW_FOCUS_LOST => .window_focus_lost,
        c.SDL_EVENT_WINDOW_CLOSE_REQUESTED => .window_close_requested,

        else => .unknown,
    };
}

fn mapKeyboardEvent(ev: c.SDL_KeyboardEvent) KeyEvent {
    return .{
        .key = @fromBackingInt(ev.key),
        .scancode = @fromBackingInt(ev.scancode),
        .repeat = ev.repeat,
        .mod = .fromSdl(ev.mod),
    };
}

fn mapMouseButtonEvent(ev: c.SDL_MouseButtonEvent) MouseButtonEvent {
    return .{
        .button = @fromBackingInt(ev.button),
        .clicks = ev.clicks,
        .x = ev.x,
        .y = ev.y,
    };
}

fn mapWindowSize(ev: c.SDL_WindowEvent) WindowSize {
    return .{
        .width = if (ev.data1 > 0) @intCast(ev.data1) else 0,
        .height = if (ev.data2 > 0) @intCast(ev.data2) else 0,
    };
}
