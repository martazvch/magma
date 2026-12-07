const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const Buffer = @import("Buffer.zig");
const TransferBuffer = @import("TransferBuffer.zig");

pass: *c.SDL_GPUCopyPass,

const Self = @This();

pub fn begin(cmd: CmdBuffer) Error!Self {
    return .{
        .pass = try errify(c.SDL_BeginGPUCopyPass(cmd.cmd)),
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPUCopyPass(self.pass);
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
        self.pass,
        &.{ .transfer_buffer = transfer.buf, .offset = @intCast(offset) },
        &.{ .buffer = dst.buffer, .offset = 0, .size = @intCast(size) },
        cycle,
    );
}
