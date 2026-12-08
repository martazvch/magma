const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");

ptr: *c.SDL_GPUCommandBuffer,

const Self = @This();

pub fn create(ctx: Context) Error!Self {
    const cmd = try errify(c.SDL_AcquireGPUCommandBuffer(ctx.device.ptr));

    return .{
        .ptr = cmd,
    };
}

pub fn submit(self: *const Self) Error!void {
    try errify(c.SDL_SubmitGPUCommandBuffer(self.ptr));
}

pub fn cancel(self: *const Self) Error!void {
    try errify(c.SDL_CancelGPUCommandBuffer(self.ptr));
}

pub fn pushVertexUniform(self: Self, slot: u32, data: *const anyopaque, size: u32) void {
    c.SDL_PushGPUVertexUniformData(self.ptr, slot, data, size);
}

pub fn pushComputeUniform(self: Self, slot: u32, data: *const anyopaque, size: u32) void {
    c.SDL_PushGPUComputeUniformData(self.ptr, slot, data, size);
}
