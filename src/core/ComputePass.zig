const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const Buffer = @import("Buffer.zig");
const Pipeline = @import("Pipeline.zig");

ptr: *c.SDL_GPUComputePass,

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
        .ptr = try errify(c.SDL_BeginGPUComputePass(
            cmd,
            null,
            0,
            @ptrCast(bindings.ptr),
            bindings.len,
        )),
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPUComputePass(self.ptr);
}

pub fn bind(self: Self, pipeline: Pipeline) void {
    c.SDL_BindGPUComputePipeline(self.ptr, pipeline.pipeline);
}

pub fn dispatch(self: Self, groups_x: u32, groups_y: u32, groups_z: u32) void {
    c.SDL_DispatchGPUCompute(self.ptr, groups_x, groups_y, groups_z);
}
