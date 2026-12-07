const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const CmdBuffer = @import("CmdBuffer.zig");
const GpuTexture = @import("GpuTexture.zig");
const Color = @import("color.zig").Color;
const Buffer = @import("Buffer.zig");
const Pipeline = @import("Pipeline.zig");
const TransferBuffer = @import("TransferBuffer.zig");

pass: *c.SDL_GPURenderPass,

const Self = @This();

pub const LoadOp = enum(c_uint) {
    load,
    clear,
    noop,
};

pub const StoreOp = enum(c_uint) {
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
    @memcpy(
        std.mem.asBytes(&target.clear_color),
        std.mem.asBytes(&color_info.clear_color),
    );
    target.load_op = @backingInt(color_info.load_op);
    target.store_op = @backingInt(color_info.store_op);

    var depth = std.mem.zeroes(c.SDL_GPUDepthStencilTargetInfo);
    depth.texture = stencil_info.texture.texture;
    depth.clear_depth = stencil_info.clear_depth;
    depth.load_op = @backingInt(stencil_info.load_op);
    depth.store_op = @backingInt(stencil_info.store_op);
    depth.stencil_load_op = @backingInt(stencil_info.stencil_load_op);
    depth.stencil_store_op = @backingInt(stencil_info.stencil_store_op);
    depth.cycle = stencil_info.cycle;

    const pass = try errify(c.SDL_BeginGPURenderPass(cmd.cmd, &target, 1, &depth));

    return .{
        .pass = pass,
    };
}

pub fn end(self: Self) void {
    c.SDL_EndGPURenderPass(self.pass);
}

// ---------
//  Binding
// ---------
pub fn bindPipeline(self: Self, pipeline: Pipeline) void {
    c.SDL_BindGPUGraphicsPipeline(self.pass, pipeline.pipeline);
}

pub fn bindVertex(self: Self, buffer: Buffer) void {
    c.SDL_BindGPUVertexBuffers(
        self.pass,
        0,
        &[_]c.SDL_GPUBufferBinding{.{ .buffer = buffer.buffer, .offset = 0 }},
        1,
    );
}

pub const ElemSize = enum(c_uint) {
    @"16" = 0,
    @"32" = 1,
};

pub fn bindIndex(self: Self, buffer: Buffer, elem_size: ElemSize) void {
    c.SDL_BindGPUIndexBuffer(
        self.pass,
        &.{ .buffer = buffer.buffer, .offset = 0 },
        @backingInt(elem_size),
    );
}

// ---------
//  Drawing
// ---------
pub fn drawIndexed(self: Self, count: u32) void {
    c.SDL_DrawGPUIndexedPrimitives(self.pass, count, 1, 0, 0, 0);
}
