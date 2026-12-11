const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");
const Buffer = @import("Buffer.zig");
const CopyPass = @import("CopyPass.zig");
const TransferBuffer = @import("TransferBuffer.zig");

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

pub fn pushFragmentUniform(self: Self, slot: u32, data: *const anyopaque, size: u32) void {
    c.SDL_PushGPUFragmentUniformData(self.ptr, slot, data, size);
}

pub fn pushComputeUniform(self: Self, slot: u32, data: *const anyopaque, size: u32) void {
    c.SDL_PushGPUComputeUniformData(self.ptr, slot, data, size);
}

pub const Upload = struct {
    dst: Buffer,
    bytes: []const u8,
};
pub fn upload(self: Self, ctx: Context, uploads: []const Upload) Error!void {
    var total: u32 = 0;
    var offset: usize = 0;

    for (uploads) |u| {
        total += @intCast(u.bytes.len);
    }

    const trans = try TransferBuffer.init(ctx, total);
    defer trans.deinit(ctx);

    {
        const data = try trans.map(ctx, false);
        defer trans.unmap(ctx);

        for (uploads) |u| {
            @memcpy(data[offset..][0..u.bytes.len], u.bytes);
            offset += u.bytes.len;
        }
    }

    const copy_pass = try CopyPass.begin(self);
    defer copy_pass.end();

    offset = 0;
    for (uploads) |u| {
        copy_pass.upload(trans, offset, u.dst, @intCast(u.bytes.len), false);
        offset += u.bytes.len;
    }
}
