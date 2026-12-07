const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const c = @import("c");
const utils = @import("utils");
const Error = utils.Error;
const errify = utils.errify;
const Context = @import("Context.zig");
const Renderer = @import("Renderer.zig");
const Window = @import("Window.zig");
const Color = @import("color.zig").Color;
const Scene = @import("../Scene.zig");
const Camera = @import("../Camera.zig");
const Event = @import("event.zig").Event;
const eventFromSdl = @import("event.zig").fromSdl;

ctx: Context,
renderer: Renderer,
running: bool,
handle_quit: bool,
last_time: u64 = 0,

const Self = @This();

pub const Opts = struct {
    video: bool = true,
    audio: bool = true,
    handle_quit: bool = true,
};

pub const RendererOpts = struct {
    clear_color: Color,
};

pub fn init(
    io: Io,
    alloc: Allocator,
    opts: Opts,
    win_opts: Window.Opts,
    renderer_opts: RendererOpts,
) Error!Self {
    var flags: u32 = 0;
    if (opts.video) flags |= c.SDL_INIT_VIDEO;
    if (opts.audio) flags |= c.SDL_INIT_AUDIO;

    if (flags == 0) {
        utils.log.err("Invalid init flags, expect at least audio or video", .{});
        return error.MagmaError;
    }

    try errify(c.SDL_Init(flags));

    var ctx = try Context.init(io, alloc, win_opts);
    errdefer ctx.deinit();

    const renderer = try Renderer.init(ctx, renderer_opts.clear_color);

    return .{
        .ctx = ctx,
        .renderer = renderer,
        .running = true,
        .handle_quit = opts.handle_quit,
    };
}

pub fn deinit(self: *Self) void {
    self.ctx.waitIdle();
    self.renderer.deinit(self.ctx);
    self.ctx.deinit();
    c.SDL_Quit();
}

pub fn pollEvent(self: *Self) ?Event {
    var raw: c.SDL_Event = undefined;

    while (c.SDL_PollEvent(&raw)) {
        const ev = eventFromSdl(raw);

        if (ev == .unknown) {
            continue;
        }

        if (ev == .quit and self.handle_quit) {
            self.running = false;
            continue;
        }

        switch (ev) {
            .quit => {
                if (self.handle_quit) self.running = false;
                continue;
            },
            .unknown => continue,
            else => {},
        }

        _ = self.renderer.ui.handleEvent(raw);

        return ev;
    }

    return null;
}

pub const Frame = struct {
    dt: f32,
    info: Renderer.FrameInfo,
};
pub fn beginFrame(self: *Self) Error!Frame {
    const info = try self.renderer.beginFrame(self.ctx);

    const now = c.SDL_GetTicksNS();
    const dt = @as(f32, @floatFromInt(now - self.last_time)) / std.time.ns_per_s;
    self.last_time = now;

    return .{
        .dt = dt,
        .info = info,
    };
}

pub fn endFrame(self: *Self) Error!void {
    return self.renderer.endFrame();
}

pub fn renderScene(self: *Self, scene: *Scene, camera: *Camera, state: Scene.State) Error!void {
    camera.update();
    try self.renderer.renderScene(scene, camera, state, self.ctx);
}
