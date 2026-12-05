const std = @import("std");
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const gfx = @import("gfx.zig");
const Context = @import("../core/Context.zig");
const Vertex = @import("../geom/vertex.zig").Vertex;
const RenderPass = @import("../core/RenderPass.zig");
const CopyPass = @import("../core/CopyPass.zig");
const CmdBuffer = @import("../core/CmdBuffer.zig");

vertex: *c.SDL_GPUBuffer,
index: *c.SDL_GPUBuffer,
vertex_count: u32,
index_count: u32,

const Self = @This();

pub fn create(
    ctx: Context,
    cmd: CmdBuffer,
    vertices: []const Vertex,
    indices: []const u32,
) Error!Self {
    const vertex = try gfx.buffer.createVertBuf(ctx.device, @intCast(@sizeOf(Vertex) * vertices.len));
    errdefer c.SDL_ReleaseGPUBuffer(ctx.device, vertex);

    const index = try gfx.buffer.createIndexBuf(ctx.device, @intCast(@sizeOf(u32) * indices.len));
    errdefer c.SDL_ReleaseGPUBuffer(ctx.device, index);

    try upload(ctx.device, cmd, &.{
        .{ .dst = vertex, .bytes = std.mem.sliceAsBytes(vertices) },
        .{ .dst = index, .bytes = std.mem.sliceAsBytes(indices) },
    });

    return .{
        .vertex = vertex,
        .index = index,
        .vertex_count = @intCast(vertices.len),
        .index_count = @intCast(indices.len),
    };
}

pub fn deinit(self: Self, ctx: Context) void {
    c.SDL_ReleaseGPUBuffer(ctx.device, self.vertex);
    c.SDL_ReleaseGPUBuffer(ctx.device, self.index);
}

/// Binds the mesh (vertex slot 0) and draws it with the pipeline already bound
pub fn draw(self: Self, pass: RenderPass) void {
    c.SDL_BindGPUVertexBuffers(
        pass,
        0,
        &[_]c.SDL_GPUBufferBinding{.{ .buffer = self.vertex, .offset = 0 }},
        1,
    );
    c.SDL_BindGPUIndexBuffer(pass, &.{ .buffer = self.index, .offset = 0 }, c.SDL_GPU_INDEXELEMENTSIZE_32BIT);
    c.SDL_DrawGPUIndexedPrimitives(pass, self.index_count, 1, 0, 0, 0);
}

pub const Upload = struct {
    dst: *c.SDL_GPUBuffer,
    bytes: []const u8,
};

/// The CPU data is copied into the transfer buffer immediately, so it can be freed after this call
/// `cmd` must not be inside a render pass
pub fn upload(ctx: Context, cmd: CmdBuffer, uploads: []const Upload) Error!void {
    var total: u32 = 0;
    for (uploads) |u| total += @intCast(u.bytes.len);

    const trans = try gfx.buffer.createTransferBuf(ctx.device, total);
    defer c.SDL_ReleaseGPUTransferBuffer(ctx.device, trans);

    const data: [*]u8 = @ptrCast(@alignCast(
        try errify(c.SDL_MapGPUTransferBuffer(ctx.device, trans, false)),
    ));

    var offset: usize = 0;
    for (uploads) |u| {
        @memcpy(data[offset..][0..u.bytes.len], u.bytes);
        offset += u.bytes.len;
    }
    c.SDL_UnmapGPUTransferBuffer(ctx.device, trans);

    const copy_pass = CopyPass.begin(cmd);
    defer copy_pass.end();
    // const copy_pass = c.SDL_BeginGPUCopyPass(cmd);
    // defer c.SDL_EndGPUCopyPass(copy_pass);

    offset = 0;
    for (uploads) |u| {
        const size: u32 = @intCast(u.bytes.len);
        c.SDL_UploadToGPUBuffer(
            copy_pass,
            &.{ .transfer_buffer = trans, .offset = @intCast(offset) },
            &.{ .buffer = u.dst, .offset = 0, .size = size },
            false,
        );
        offset += u.bytes.len;
    }
}
