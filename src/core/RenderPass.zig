const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const GpuTexture = @import("GpuTexture.zig");
const Color = @import("color.zig").Color;

pass: *c.SDL_GPURenderPass,

const Self = @This();

pub const LoadOp = enum(c_int) {
    load,
    clear,
    noop,
};

pub const StoreOp = enum(c_int) {
    store,
    noop,
    resolve,
    resolve_and_store,
};

pub const ColorTargetInfo = struct {
    texture: GpuTexture,
    clear_color: Color,
    load_op: LoadOp = .clear,
    store_op: StoreOp = .store,
};

pub const DepthStencilTargetInfo = struct {
    texture: GpuTexture,
    clear_depth: f32 = 1,
    load_op: LoadOp = .clear,
    store_op: StoreOp = .noop,
    stencil_load_op: LoadOp = .noop,
    stencil_store_op: StoreOp = .noop,
    cycle: bool = true,
};

pub fn begin(
    cmd: CmdBuffer,
    color_info: ColorTargetInfo,
    stencil_info: DepthStencilTargetInfo,
) Error!Self {
    var target = std.mem.zeroes(c.SDL_GPUColorTargetInfo);
    target.texture = color_info.texture.texture;
    target.clear_color = color_info.clear_color;
    target.load_op = color_info.load_op;
    target.store_op = color_info.store_op;

    var depth = std.mem.zeroes(c.SDL_GPUDepthStencilTargetInfo);
    depth.texture = stencil_info.texture.texture;
    depth.clear_depth = stencil_info.clear_depth;
    depth.load_op = stencil_info.load_op;
    depth.store_op = stencil_info.store_op;
    depth.stencil_load_op = stencil_info.stencil_load_op;
    depth.stencil_store_op = stencil_info.stencil_store_op;
    depth.cycle = stencil_info.cycle;

    const pass = try errify(c.SDL_BeginGPURenderPass(cmd, &target, 1, &depth));

    return .{
        .pass = pass,
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPURenderPass(self.pass);
}
