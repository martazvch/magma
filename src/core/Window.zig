const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const c = @import("c");
const utils = @import("utils");
const Error = utils.Error;
const errify = utils.errify;

ptr: *c.SDL_Window,

const Self = @This();

pub const Opts = struct {
    title: [:0]const u8,
    width: u32,
    height: u32,
    opts: Mods = .{},
};

pub const Mods = packed struct(u64) {
    full_screen: bool = false,
    _pad0: u2 = undefined,
    hidden: bool = false,
    borderless: bool = false,
    resizable: bool = true,
    minimized: bool = false,
    maximized: bool = false,
    _pad1: u56 = undefined,
};

pub fn init(opts: Opts) Error!Self {
    const window = try errify(c.SDL_CreateWindow(
        opts.title,
        @intCast(opts.width),
        @intCast(opts.height),
        @bitCast(opts.opts),
    ));

    return .{
        .ptr = window,
    };
}

pub fn deinit(self: Self) void {
    c.SDL_DestroyWindow(self.ptr);
}

pub fn setTitle(self: Self, comptime fmt: []const u8, args: anytype) Error!void {
    var buf: [128]u8 = undefined;
    const written = std.fmt.bufPrintSentinel(&buf, fmt, args, 0) catch |err| switch (err) {
        error.NoSpaceLeft => b: {
            utils.log.warn("Window title too long, maximum is 128 chars", .{});
            break :b "Window";
        },
    };
    try errify(c.SDL_SetWindowTitle(self.ptr, written));
}
