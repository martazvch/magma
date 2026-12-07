const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");

cmd: *c.SDL_GPUCommandBuffer,

const Self = @This();

pub fn create(ctx: Context) Error!Self {
    const cmd = try errify(c.SDL_AcquireGPUCommandBuffer(ctx.device));

    return .{
        .cmd = cmd,
    };
}

pub fn submit(self: *const Self) Error!void {
    try errify(c.SDL_SubmitGPUCommandBuffer(self.cmd));
}

pub fn pushVertexUniform(self: Self, data: *anyopaque, size: u32) void {
    c.SDL_PushGPUVertexUniformData(self.cmd, 0, data, size);
}
