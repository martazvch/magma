const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const Buffer = @import("Buffer.zig");

pass: *c.SDL_GPUComputePass,

const Self = @This();

pub const Binding = extern struct {
    buffer: Buffer,
    cycle: bool = false,
    _pad: u24 = 0,
};

// Checks the validity of pointer cast
comptime {
    const info = @typeInfo(Buffer);
    std.debug.assert(info.@"struct".field_types.len == 1);
    std.debug.assert(info.@"struct".field_types[0] == *c.SDL_GPUBuffer);
}

pub fn begin(cmd: CmdBuffer, bindings: []const Binding) Error!Self {
    return .{
        .pass = try errify(c.SDL_BeginGPUComputePass(cmd, null, 0, @ptrCast(bindings.ptr), 1)),
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPUComputePass(self.pass);
}
