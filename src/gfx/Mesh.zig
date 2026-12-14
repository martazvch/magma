const std = @import("std");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Buffer = @import("../core/Buffer.zig");
const TransferBuffer = @import("../core/TransferBuffer.zig");
const Context = @import("../core/Context.zig");
const RenderPass = @import("../core/RenderPass.zig");
const CopyPass = @import("../core/CopyPass.zig");
const CmdBuffer = @import("../core/CmdBuffer.zig");
const geom = @import("../geom/geom.zig");
const Vertex = geom.Vertex;

index: Buffer,
vertex: Buffer,
index_count: u32,
vertex_count: u32,

const Self = @This();

pub const Kind = union(enum) {
    triangle,
    cube,
    quad,
    plane: geom.plane.Opts,
    cube_sphere: geom.cube_sphere.Opts,
    any: geom.Data,
};
pub fn init(ctx: Context, cmd: CmdBuffer, kind: Kind) Error!Self {
    var data, const owned = switch (kind) {
        .triangle => .{ geom.triangle.init(), false },
        .cube => .{ geom.cube.init(), false },
        .quad => .{ geom.plane.init(ctx.alloc, .{ .quad_count = 1 }), true },
        .plane => |opts| .{ geom.plane.init(ctx.alloc, opts), true },
        .cube_sphere => |opts| .{ geom.cube_sphere.init(ctx.alloc, opts), true },
        .any => |data| .{ data, false },
    };
    defer if (owned) {
        data.deinit(ctx.alloc);
    };

    const vertex = try Buffer.init(
        ctx,
        @intCast(@sizeOf(Vertex) * data.vertices.len),
        .{ .vertex = true },
    );
    errdefer vertex.deinit(ctx);

    const index = try Buffer.init(
        ctx,
        @intCast(@sizeOf(geom.Data.Index) * data.indices.len),
        .{ .index = true },
    );
    errdefer index.deinit(ctx);

    try cmd.upload(ctx, &.{
        .{ .dst = vertex, .bytes = std.mem.sliceAsBytes(data.vertices) },
        .{ .dst = index, .bytes = std.mem.sliceAsBytes(data.indices) },
    });

    return .{
        .vertex = vertex,
        .index = index,
        .vertex_count = @intCast(data.vertices.len),
        .index_count = @intCast(data.indices.len),
    };
}

pub fn deinit(self: Self, ctx: Context) void {
    self.vertex.deinit(ctx);
    self.index.deinit(ctx);
}

/// Binds the mesh and draws it with the pipeline already bound
pub fn draw(self: Self, pass: RenderPass) void {
    pass.bindVertex(self.vertex);
    pass.bindIndex(self.index, .@"32");
    pass.drawIndexed(self.index_count);
}
