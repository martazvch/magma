const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const Buffer = @import("Buffer.zig");
const TransferBuffer = @import("TransferBuffer.zig");

ptr: *c.SDL_GPUCopyPass,

const Self = @This();

pub fn begin(cmd: CmdBuffer) Error!Self {
    return .{
        .ptr = try errify(c.SDL_BeginGPUCopyPass(cmd.ptr)),
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPUCopyPass(self.ptr);
}

pub fn upload(
    self: Self,
    transfer: TransferBuffer,
    offset: usize,
    dst: Buffer,
    size: usize,
    cycle: bool,
) void {
    c.SDL_UploadToGPUBuffer(
        self.ptr,
        &.{ .transfer_buffer = transfer.ptr, .offset = @intCast(offset) },
        &.{ .buffer = dst.ptr, .offset = 0, .size = @intCast(size) },
        cycle,
    );
}
