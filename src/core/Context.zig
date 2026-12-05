const builtin = @import("builtin");
const c = @import("c");
const utils = @import("utils");
const Error = utils.Error;
const errify = utils.errify;
const GpuTexture = @import("GpuTexture.zig");
const CmdBuffer = @import("CmdBuffer.zig");

window: *c.SDL_Window,
device: *c.SDL_GPUDevice,
format: c.SDL_GPUTextureFormat,

pub const Opts = packed struct(u64) {
    full_screen: bool = false,
    _pad0: u2 = undefined,
    hidden: bool = false,
    borderless: bool = false,
    resizable: bool = true,
    minimized: bool = false,
    maximazed: bool = false,
    _pad1: u56 = undefined,
};

const Self = @This();

pub fn init(title: [:0]const u8, w: u32, h: u32, opts: Opts) Error!Self {
    const window = try errify(c.SDL_CreateWindow(
        title,
        @intCast(w),
        @intCast(h),
        @bitCast(opts),
    ));
    errdefer c.SDL_DestroyWindow(window);

    const formats = c.SDL_GPU_SHADERFORMAT_SPIRV | c.SDL_GPU_SHADERFORMAT_DXIL | c.SDL_GPU_SHADERFORMAT_MSL;
    const device = try errify(c.SDL_CreateGPUDevice(formats, builtin.mode == .debug, null));
    errdefer c.SDL_DestroyGPUDevice(device);

    try errify(c.SDL_ClaimWindowForGPUDevice(device, window));

    return .{
        .window = window,
        .device = device,
        .format = c.SDL_GetGPUSwapchainTextureFormat(device, window),
    };
}

pub fn deinit(self: *Self) void {
    c.SDL_ReleaseWindowFromGPUDevice(self.device, self.window);
    c.SDL_DestroyGPUDevice(self.device);
    c.SDL_DestroyWindow(self.window);
}

/// Call before destroying anything that owns GPU resources
pub fn waitIdle(self: *const Self) void {
    _ = c.SDL_WaitForGPUIdle(self.device);
}

pub fn acquireCmdBuffer(self: Self) Error!CmdBuffer {
    return CmdBuffer.create(self);
}

pub fn acquireSwapchainTexture(
    self: Self,
    cmd: CmdBuffer,
) Error!?GpuTexture {
    var swapchain_opt: ?*c.SDL_GPUTexture = null;
    var width: u32, var height: u32 = .{ 0, 0 };
    const acquired = c.SDL_WaitAndAcquireGPUSwapchainTexture(cmd.cmd, self.window, &swapchain_opt, &width, &height);

    if (!acquired) _ = c.SDL_CancelGPUCommandBuffer(cmd.cmd);
    try errify(acquired);

    const swapchain = swapchain_opt orelse return null;
    return .{
        .width = width,
        .height = height,
        .texture = swapchain,
    };
}
