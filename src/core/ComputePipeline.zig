const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");
const CmdBuffer = @import("CmdBuffer.zig");
const Shader = @import("Shader.zig");
const ComputePass = @import("ComputePass.zig");

ptr: *c.SDL_GPUComputePipeline,
/// Must match local_size_x / local_size_y in the shader
groups: u32,

const Self = @This();

pub fn init(
    ctx: Context,
    code: []const u8,
    groups: u32,
    storage_buf_count: u32,
    uniform_buf_count: u32,
) Error!Self {
    var info = std.mem.zeroes(c.SDL_GPUComputePipelineCreateInfo);
    info.code = code.ptr;
    info.code_size = code.len;
    info.entrypoint = Shader.ENTRY_POINT;
    info.format = Shader.FORMAT;
    info.num_readwrite_storage_buffers = storage_buf_count;
    info.num_uniform_buffers = uniform_buf_count;
    info.threadcount_x = groups;
    info.threadcount_y = groups;
    info.threadcount_z = 1;

    const pipeline = try errify(c.SDL_CreateGPUComputePipeline(ctx.device.ptr, &info));

    return .{
        .ptr = pipeline,
        .groups = groups,
    };
}

pub fn deinit(self: Self, ctx: Context) void {
    c.SDL_ReleaseGPUComputePipeline(ctx.device.ptr, self.ptr);
}

pub fn dispatch(
    self: Self,
    cmd: CmdBuffer,
    bindings: []const ComputePass.Binding,
    uniform_data: *const anyopaque,
    uniform_size: usize,
    side_size: u32,
) Error!void {
    const pass = try ComputePass.begin(cmd, bindings);
    defer pass.end();

    pass.bind(self);
    cmd.pushComputeUniform(0, uniform_data, @intCast(uniform_size));

    const groups: u32 = (side_size + self.groups - 1) / self.groups;
    pass.dispatch(groups, groups, 1);
}
