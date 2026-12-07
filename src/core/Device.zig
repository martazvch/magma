const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const builtin = @import("builtin");
const c = @import("c");
const utils = @import("utils");
const Error = utils.Error;
const errify = utils.errify;
const Window = @import("Window.zig");

ptr: *c.SDL_GPUDevice,

const Self = @This();

pub fn init() Error!Self {
    const formats =
        c.SDL_GPU_SHADERFORMAT_SPIRV |
        c.SDL_GPU_SHADERFORMAT_DXIL |
        c.SDL_GPU_SHADERFORMAT_MSL;

    const device = try errify(c.SDL_CreateGPUDevice(
        formats,
        builtin.mode == .debug,
        null,
    ));

    return .{
        .ptr = device,
    };
}

pub fn deinit(self: Self) void {
    c.SDL_DestroyGPUDevice(self.ptr);
}

pub fn claimWindow(self: Self, window: Window) Error!void {
    try errify(c.SDL_ClaimWindowForGPUDevice(self.ptr, window.ptr));
}

pub fn releaseWindow(self: Self, window: Window) void {
    c.SDL_ReleaseWindowFromGPUDevice(self.ptr, window.ptr);
}

pub fn getSwapchainFormat(self: Self, window: Window) c.SDL_GPUTextureFormat {
    return c.SDL_GetGPUSwapchainTextureFormat(self.ptr, window.ptr);
}

pub fn waitIdle(self: Self) void {
    _ = c.SDL_WaitForGPUIdle(self.ptr);
}
