const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const Buffer = @import("Buffer.zig");
const ComputePipeline = @import("ComputePipeline.zig");

ptr: *c.SDL_GPUComputePass,

const Self = @This();

pub const Binding = extern struct {
    buffer: ?*c.SDL_GPUBuffer,
    cycle: bool,
    padding1: u8 = 0,
    padding2: u8 = 0,
    padding3: u8 = 0,

    pub fn init(buffer: Buffer, cycle: bool) Binding {
        return .{
            .buffer = buffer.ptr,
            .cycle = cycle,
        };
    }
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
            cmd.ptr,
            null,
            0,
            @ptrCast(bindings.ptr),
            @intCast(bindings.len),
        )),
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPUComputePass(self.ptr);
}

pub fn bind(self: Self, pipeline: ComputePipeline) void {
    c.SDL_BindGPUComputePipeline(self.ptr, pipeline.ptr);
}

pub fn dispatch(self: Self, groups_x: u32, groups_y: u32, groups_z: u32) void {
    c.SDL_DispatchGPUCompute(self.ptr, groups_x, groups_y, groups_z);
}
