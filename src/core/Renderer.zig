const std = @import("std");
const Io = std.Io;
const Allocator = std.Allocator;
const builtin = @import("builtin");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Scene = @import("../Scene.zig");
const Camera = @import("../Camera.zig");
const Context = @import("Context.zig");
const Color = @import("color.zig").Color;
const GpuTexture = @import("GpuTexture.zig");
const CmdBuffer = @import("CmdBuffer.zig");
const RenderPass = @import("RenderPass.zig");
const Ui = @import("Ui.zig");

clear_color: Color,
depth_tex: ?GpuTexture = null,
frame: Frame = undefined,
ui: *Ui,

const Self = @This();
pub const DEPTH_FORMAT = c.SDL_GPU_TEXTUREFORMAT_D32_FLOAT;

const Frame = struct {
    cmd: CmdBuffer,
    swapchain: ?GpuTexture,

    pub fn end(self: *const Frame) Error!void {
        try self.cmd.submit();
    }
};

pub const FrameInfo = struct {
    resized: bool,
    width: u32,
    height: u32,
};

pub fn init(io: Io, alloc: Allocator, ctx: Context, clear_color: Color) Error!Self {
    const ui = try Ui.create(io, alloc, ctx);

    return .{
        .ui = ui,
        .clear_color = clear_color,
    };
}

pub fn deinit(self: *Self, alloc: Allocator, ctx: Context) void {
    if (self.depth_tex) |tex| {
        tex.destroy(ctx);
    }
    self.ui.destroy(alloc);
}

pub fn beginFrame(self: *Self, ctx: Context) Error!FrameInfo {
    const cmd = try ctx.acquireCmdBuffer();
    const swapchain = try ctx.acquireSwapchainTexture(cmd);
    errdefer cmd.submit() catch {};

    var resized = false;
    var width: u32 = 0;
    var height: u32 = 0;

    if (swapchain) |sc| {
        width = sc.width;
        height = sc.height;
        resized = try self.ensureDepth(width, height, ctx);
    }

    self.frame = .{
        .cmd = cmd,
        .swapchain = swapchain,
    };

    return .{
        .resized = resized,
        .width = width,
        .height = height,
    };
}

pub fn endFrame(self: *Self) Error!void {
    self.ui.endFrame();
    try self.frame.cmd.submit();
}

pub fn renderScene(
    self: *Self,
    scene: *Scene,
    cam: *Camera,
    state: Scene.State,
    ctx: Context,
) Error!void {
    const swapchain = self.frame.swapchain orelse return;
    try scene.update(ctx, self.frame.cmd, cam, state);

    try self.ui.beginFrame(self.frame.cmd.cmd, swapchain.texture);
    try scene.drawUi();

    const pass = try RenderPass.begin(
        self.frame.cmd,
        .{ .texture = swapchain, .clear_color = self.clear_color },
        .{ .texture = self.depth_tex.? },
    );
    defer pass.end();

    try scene.draw(self.frame.cmd, pass, state);
}

fn ensureDepth(self: *Self, w: u32, h: u32, ctx: Context) Error!bool {
    if (self.depth_tex) |old| {
        if (old.width == w and old.height == h) {
            return false;
        }

        old.destroy(ctx);
    }

    self.depth_tex = try GpuTexture.create(ctx, .{
        .width = w,
        .height = h,
        .usage = .depth_stencil_target,
    });

    return true;
}
