const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const GpuTexture = @import("GpuTexture.zig");
const Color = @import("color.zig").Color;

pass: *c.SDL_GPUCopyPass,

const Self = @This();

pub fn begin(cmd: CmdBuffer) Self {
    return .{
        .pass = c.SDL_BeginGPUCopyPass(cmd),
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPUCopyPass(self.pass);
}
