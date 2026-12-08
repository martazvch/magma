const std = @import("std");
const Allocator = std.mem.Allocator;
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const oom = utils.oom;
const Error = utils.Error;
const gfx = @import("gfx.zig");
const Mesh = @import("Mesh.zig");
const Context = @import("../core/Context.zig");
const Shader = @import("../core/Shader.zig");
const CmdBuffer = @import("../core/CmdBuffer.zig");
const Buffer = @import("../core/Buffer.zig");
const ComputePipeline = @import("../core/ComputePipeline.zig");
const Vertex = @import("../geom/vertex.zig").Vertex;

const Self = @This();

const Params = extern struct {
    quads: u32,
    side: u32,
    amplitude: f32,
    frequency: f32,
};

pub const Settings = struct {
    quads: u32,
    amplitude: f32,
    frequency: f32,
};

pipeline: ComputePipeline,

pub fn init(ctx: Context, code: []const u8) Error!Self {
    return .{
        .pipeline = try .init(ctx, code, 8, 1, 1),
    };
}

pub fn deinit(self: Self, ctx: Context) void {
    self.pipeline.deinit(ctx);
}

pub fn createMesh(self: Self, ctx: Context, cmd: CmdBuffer, s: Settings) Error!Mesh {
    std.debug.assert(s.quads > 0);

    const side: u32 = s.quads + 1;
    const vertex_count: u32 = side * side;

    const vertex = try Buffer.init(
        ctx,
        vertex_count * @sizeOf(Vertex),
        .{ .vertex = true, .compute_storage_write = true },
    );
    errdefer vertex.deinit(ctx);

    const indices = makeIndices(ctx.alloc, s.quads);
    defer ctx.alloc.free(indices);

    const index = try Buffer.init(
        ctx,
        @intCast(@sizeOf(u32) * indices.len),
        .{ .index = true },
    );
    errdefer index.deinit(ctx);

    try Mesh.upload(ctx, cmd, &.{
        .{ .dst = index, .bytes = std.mem.sliceAsBytes(indices) },
    });

    try self.dispatch(cmd, vertex, s);

    return .{
        .vertex = vertex,
        .index = index,
        .vertex_count = vertex_count,
        .index_count = @intCast(indices.len),
    };
}

fn makeIndices(alloc: Allocator, quads: u32) []u32 {
    const side: u32 = quads + 1;
    var indices = std.ArrayList(u32).initCapacity(alloc, quads * quads * 6) catch oom();

    for (0..quads) |y| {
        for (0..quads) |x| {
            const i: u32 = @as(u32, @intCast(y)) * side + @as(u32, @intCast(x));
            indices.appendSliceAssumeCapacity(&.{
                i,     i + side, i + 1,
                i + 1, i + side, i + side + 1,
            });
        }
    }

    return indices.toOwnedSlice(alloc) catch oom();
}

pub fn dispatch(self: Self, cmd: CmdBuffer, vertices: Buffer, s: Settings) Error!void {
    const params: Params = .{
        .quads = s.quads,
        .side = s.quads + 1,
        .amplitude = s.amplitude,
        .frequency = s.frequency,
    };

    try self.pipeline.dispatch(
        cmd,
        &.{.init(vertices, false)},
        &params,
        @sizeOf(Params),
        params.side,
    );
}
