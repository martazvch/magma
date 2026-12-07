const std = @import("std");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Buffer = @import("../core/Buffer.zig");
const TransferBuffer = @import("../core/TransferBuffer.zig");
const Context = @import("../core/Context.zig");
const Vertex = @import("../geom/vertex.zig").Vertex;
const RenderPass = @import("../core/RenderPass.zig");
const CopyPass = @import("../core/CopyPass.zig");
const CmdBuffer = @import("../core/CmdBuffer.zig");

vertex: Buffer,
index: Buffer,
vertex_count: u32,
index_count: u32,

const Self = @This();

pub fn create(
    ctx: Context,
    cmd: CmdBuffer,
    vertices: []const Vertex,
    indices: []const u32,
) Error!Self {
    const vertex = try Buffer.init(ctx.device.ptr, @intCast(@sizeOf(Vertex) * vertices.len), .{ .vertex = true });
    errdefer vertex.deinit(ctx.device.ptr);

    const index = try Buffer.init(ctx.device.ptr, @intCast(@sizeOf(u32) * indices.len), .{ .index = true });
    errdefer index.deinit(ctx.device.ptr);

    try upload(ctx, cmd, &.{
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
    self.vertex.deinit(ctx.device.ptr);
    self.index.deinit(ctx.device.ptr);
}

/// Binds the mesh and draws it with the pipeline already bound
pub fn draw(self: Self, pass: RenderPass) void {
    pass.bindVertex(self.vertex);
    pass.bindIndex(self.index, .@"32");
    pass.drawIndexed(self.index_count);
}

pub const Upload = struct {
    dst: Buffer,
    bytes: []const u8,
};

pub fn upload(ctx: Context, cmd: CmdBuffer, uploads: []const Upload) Error!void {
    var total: u32 = 0;
    for (uploads) |u| total += @intCast(u.bytes.len);

    const trans = try TransferBuffer.init(ctx.device.ptr, total);
    defer trans.deinit(ctx.device.ptr);

    const data = try trans.map(ctx.device.ptr, false);

    var offset: usize = 0;
    for (uploads) |u| {
        @memcpy(data[offset..][0..u.bytes.len], u.bytes);
        offset += u.bytes.len;
    }
    trans.unmap(ctx.device.ptr);

    const copy_pass = try CopyPass.begin(cmd);
    defer copy_pass.end();

    offset = 0;
    for (uploads) |u| {
        const size: u32 = @intCast(u.bytes.len);
        copy_pass.upload(trans, offset, u.dst, size, false);
        offset += u.bytes.len;
    }
}
