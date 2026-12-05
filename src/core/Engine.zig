const c = @import("c");
const utils = @import("utils");
const Error = utils.Error;
const errify = utils.errify;
const Context = @import("Context.zig");
const Renderer = @import("Renderer.zig");
const Color = @import("color.zig").Color;
const Scene = @import("../Scene.zig");
const Camera = @import("../Camera.zig");

ctx: Context,
renderer: Renderer,
running: bool,
user_event: UserEventFn,

const Self = @This();
const UserEventFn = *const fn (event: c.SDL_Event) void;

pub const Opts = struct {
    flags: Flags = .{},
    user_event: ?UserEventFn = null,
};

pub const Flags = struct {
    video: bool = true,
    audio: bool = true,
};

pub const WindowOpts = struct {
    name: [:0]const u8,
    width: u32,
    height: u32,
    opts: Context.Opts = .{},
};

pub const RendererOpts = struct {
    clear_color: Color,
};

pub fn init(opts: Opts, win_opts: WindowOpts, renderer_opts: RendererOpts) Error!Self {
    var flags: u32 = 0;
    if (opts.flags.video) flags |= c.SDL_INIT_VIDEO;
    if (opts.flags.audio) flags |= c.SDL_INIT_AUDIO;

    if (flags == 0) {
        utils.log.err("Invalid init flags, expect at least audio or video", .{});
        return error.MagmaError;
    }

    try errify(c.SDL_Init(flags));

    var ctx = try Context.init(win_opts.name, win_opts.width, win_opts.height, win_opts.opts);
    errdefer ctx.deinit();

    const renderer = try Renderer.init(renderer_opts.clear_color);

    return .{
        .ctx = ctx,
        .renderer = renderer,
        .running = true,
        .user_event = opts.user_event orelse dummyUserEventFn,
    };
}

pub fn deinit(self: *Self) void {
    self.renderer.deinit(self.ctx);
    self.ctx.deinit();
}

pub fn event(self: *Self) void {
    var ev: c.SDL_Event = undefined;

    while (c.SDL_PollEvent(&ev)) {
        if (ev.type == c.SDL_EVENT_QUIT) {
            self.running = false;
            continue;
        }

        // User event
        self.user_event(ev);
    }
}

fn dummyUserEventFn(_: c.SDL_Event) void {}

pub fn beginFrame(self: *Self) Error!Renderer.FrameInfo {
    return self.renderer.beginFrame(self.ctx);
}

pub fn endFrame(self: *Self) Error!void {
    return self.renderer.endFrame();
}

pub fn renderScene(self: *Self, scene: Scene, camera: *Camera, state: Scene.State) Error!void {
    try self.renderer.renderScene(scene, camera, state, self.ctx);
}
