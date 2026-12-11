const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");
const CmdBuffer = @import("CmdBuffer.zig");
const Shader = @import("Shader.zig");
const ComputePass = @import("ComputePass.zig");
const Dispatch = @import("Dispatch.zig");

ptr: *c.SDL_GPUComputePipeline,
/// Must match local_size_[x, y, z] in the shader
group_sizes: GroupSizes,

const Self = @This();

pub const GroupSizes = struct {
    x: u32,
    y: u32 = 1,
    z: u32 = 1,
};
pub const Desc = struct {
    group_sizes: GroupSizes,
    storage_buffer_count: u32 = 1,
    uniform_buffer_count: u32 = 1,
};
pub fn init(ctx: Context, code: []const u8, desc: Desc) Error!Self {
    var info = std.mem.zeroes(c.SDL_GPUComputePipelineCreateInfo);
    info.code = code.ptr;
    info.code_size = code.len;
    info.entrypoint = Shader.ENTRY_POINT;
    info.format = Shader.FORMAT;
    info.num_readwrite_storage_buffers = desc.storage_buffer_count;
    info.num_uniform_buffers = desc.uniform_buffer_count;
    info.threadcount_x = desc.group_sizes.x;
    info.threadcount_y = desc.group_sizes.y;
    info.threadcount_z = desc.group_sizes.z;

    const pipeline = try errify(c.SDL_CreateGPUComputePipeline(ctx.device.ptr, &info));

    return .{
        .ptr = pipeline,
        .group_sizes = desc.group_sizes,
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
    disp: Dispatch,
) Error!void {
    const pass = try ComputePass.begin(cmd, bindings);
    defer pass.end();

    pass.bind(self);
    cmd.pushComputeUniform(0, uniform_data, @intCast(uniform_size));

    // workgroups = ceil(elements / threads_per_group)
    const gx = (disp.x + self.group_sizes.x - 1) / self.group_sizes.x;
    const gy = (disp.y + self.group_sizes.y - 1) / self.group_sizes.y;
    const gz = (disp.z + self.group_sizes.z - 1) / self.group_sizes.z;
    pass.dispatch(gx, gy, gz);
}
