const std = @import("std");
const Allocator = std.mem.Allocator;
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Shader = @import("Shader.zig");
const Context = @import("Context.zig");
const Renderer = @import("Renderer.zig");
const GpuTexture = @import("GpuTexture.zig");

pipeline: *c.SDL_GPUGraphicsPipeline,

const Self = @This();

pub const Desc = struct {
    attrs: []const VertexAttribute,
    vert_buffers: []const VertexBufferDescription,
    fill_mode: FillMode = .fill,
    cull_mode: CullMode = .back,
    enable_depth_test: bool = true,
    enable_depth_write: bool = true,
};

pub const FillMode = enum(c_uint) {
    fill,
    line,
};

pub const CullMode = enum(c_uint) {
    none,
    front,
    back,
};

pub const VertexAttribute = extern struct {
    location: u32,
    buffer_slot: u32,
    format: VertexElemFormat,
    offset: u32,
};

pub const VertexElemFormat = enum(c_uint) {
    invalid,
    int,
    int2,
    int3,
    int4,
    uint,
    uint2,
    uint3,
    uint4,
    float,
    float2,
    float3,
    float4,
    byte2,
    byte4,
    ubyte2,
    ubyte4,
    byte2_norm,
    byte4_norm,
    ubyte2_norm,
    ubyte4_norm,
    short2,
    short4,
    ushort2,
    ushort4,
    short2_norm,
    short4_norm,
    ushort2_norm,
    ushort4_norm,
    half2,
    half4,
};

pub const VertexBufferDescription = extern struct {
    slot: u32,
    pitch: u32,
    input_rate: VertexInputRate,
    instance_step_rate: u32 = 0,
};

pub const VertexInputRate = enum(c_uint) {
    vertex,
    instance,
};

pub fn init(
    alloc: Allocator,
    ctx: Context,
    comptime shader_name: []const u8,
    desc: Desc,
) Error!Self {
    var shader = try Shader.init(ctx.device, alloc, shader_name);
    defer shader.deinit(ctx.device);

    var color_target = std.mem.zeroes(c.SDL_GPUColorTargetDescription);
    color_target.format = ctx.format;
    color_target.blend_state = std.mem.zeroes(c.SDL_GPUColorTargetBlendState);

    var info = std.mem.zeroes(c.SDL_GPUGraphicsPipelineCreateInfo);
    info.vertex_shader = shader.vert;
    info.fragment_shader = shader.frag;
    info.primitive_type = c.SDL_GPU_PRIMITIVETYPE_TRIANGLELIST;

    info.vertex_input_state = .{
        .vertex_buffer_descriptions = @ptrCast(desc.vert_buffers.ptr),
        .num_vertex_buffers = @intCast(desc.vert_buffers.len),
        .vertex_attributes = @ptrCast(desc.attrs.ptr),
        .num_vertex_attributes = @intCast(desc.attrs.len),
    };

    var target_info = std.mem.zeroes(c.SDL_GPUGraphicsPipelineTargetInfo);
    target_info.num_color_targets = 1;
    target_info.color_target_descriptions = &color_target;
    target_info.has_depth_stencil_target = desc.enable_depth_test;
    target_info.depth_stencil_format = Renderer.DEPTH_FORMAT;
    info.target_info = target_info;

    var depth_state = std.mem.zeroes(c.SDL_GPUDepthStencilState);
    depth_state.enable_depth_test = desc.enable_depth_test;
    depth_state.enable_depth_write = desc.enable_depth_write;
    depth_state.compare_op = c.SDL_GPU_COMPAREOP_LESS;
    info.depth_stencil_state = depth_state;

    var raster_state = std.mem.zeroes(c.struct_SDL_GPURasterizerState);
    raster_state.fill_mode = @backingInt(desc.fill_mode);
    raster_state.cull_mode = @backingInt(desc.cull_mode);
    raster_state.front_face = c.SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE;
    info.rasterizer_state = raster_state;

    var multisample_state = std.mem.zeroes(c.struct_SDL_GPUMultisampleState);
    multisample_state.sample_count = c.SDL_GPU_SAMPLECOUNT_1;
    info.multisample_state = multisample_state;

    const pipeline = try errify(c.SDL_CreateGPUGraphicsPipeline(ctx.device, &info));

    return .{
        .pipeline = pipeline,
    };
}

pub fn deinit(self: *Self, ctx: Context) void {
    c.SDL_ReleaseGPUGraphicsPipeline(ctx.device, self.pipeline);
}

// pub const Pipelines = struct {
//     fill: *c.SDL_GPUGraphicsPipeline,
//     line: *c.SDL_GPUGraphicsPipeline,
//
//     pub fn init(
//         alloc: Allocator,
//         ctx: Context,
//         comptime shader_name: []const u8,
//         common_desc: Desc,
//     ) Error!Pipelines {
//         var desc = common_desc;
//         desc.fill_mode = c.SDL_GPU_FILLMODE_FILL;
//
//         const pipeline_fill = try init(alloc, ctx, shader_name, desc);
//
//         desc.fill_mode = c.SDL_GPU_FILLMODE_LINE;
//         const pipeline_line = try init(alloc, ctx, shader_name, desc);
//
//         return .{ .fill = pipeline_fill, .line = pipeline_line };
//     }
//
//     pub fn deinit(self: *Pipelines, ctx: Context) void {
//         c.SDL_ReleaseGPUGraphicsPipeline(ctx.device, self.fill);
//         c.SDL_ReleaseGPUGraphicsPipeline(ctx.device, self.line);
//     }
// };

// pub const ColorTargetDescription = struct {
//     format: GpuTexture.Format,
//     blend_state: ColorTargetBlendState = .{},
// };
//
// pub const ColorTargetBlendState = struct {
//     src_color_blendfactor: BlendFactor = .invalid,
//     dst_color_blendfactor: BlendFactor = .invalid,
//     color_blend_op: BlendOp = .invalid,
//     src_alpha_blendfactor: BlendFactor = .invalid,
//     dst_alpha_blendfactor: BlendFactor = .invalid,
//     alpha_blend_op: BlendOp = .invalid,
//     color_write_mask: u8 = 0,
//     enable_blend: bool = false,
//     enable_color_write_mask: bool = false,
//     padding1: u8 = 0,
//     padding2: u8 = 0,
// };
//
// const BlendFactor = enum(c_uint) {
//     invalid,
//     zero,
//     one,
//     src_color,
//     one_minus_src_color,
//     dst_color,
//     one_minus_dst_color,
//     src_alpha,
//     one_minus_src_alpha,
//     dst_alpha,
//     one_minus_dst_alpha,
//     constant_color,
//     one_minus_constant_color,
//     src_alpha_saturate,
// };
//
// const BlendOp = enum(c_uint) {
//     invalid,
//     add,
//     subtract,
//     reverse_subtract,
//     min,
//     max,
// };
