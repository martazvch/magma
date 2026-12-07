const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const builtin = @import("builtin");
const c = @import("c");
const utils = @import("utils");
const Error = utils.Error;
const errify = utils.errify;
const GpuTexture = @import("GpuTexture.zig");
const CmdBuffer = @import("CmdBuffer.zig");
const Window = @import("Window.zig");
const Device = @import("Device.zig");

io: Io,
alloc: Allocator,
window: Window,
device: Device,
format: c.SDL_GPUTextureFormat,

const Self = @This();

pub fn init(io: Io, alloc: Allocator, win_opts: Window.Opts) Error!Self {
    const window = try Window.init(win_opts);
    errdefer window.deinit();

    const device = try Device.init();
    errdefer device.deinit();
    try device.claimWindow(window);

    return .{
        .io = io,
        .alloc = alloc,
        .window = window,
        .device = device,
        .format = device.getSwapchainFormat(window),
    };
}

pub fn deinit(self: *Self) void {
    self.device.releaseWindow(self.window);
    self.device.deinit();
    self.window.deinit();
}

/// Call before destroying anything that owns GPU resources
pub fn waitIdle(self: *const Self) void {
    self.device.waitIdle();
}

pub fn acquireCmdBuffer(self: Self) Error!CmdBuffer {
    return CmdBuffer.create(self);
}

pub fn acquireSwapchainTexture(self: Self, cmd: CmdBuffer) Error!?GpuTexture {
    var res: GpuTexture = undefined;
    var swapchain: ?*c.SDL_GPUTexture = null;

    try errify(c.SDL_WaitAndAcquireGPUSwapchainTexture(
        cmd.ptr,
        self.window.ptr,
        &swapchain,
        &res.width,
        &res.height,
    ));

    // Minimized / occluded
    res.ptr = swapchain orelse return null;

    return res;
}
