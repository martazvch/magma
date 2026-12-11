const std = @import("std");
const Allocator = std.mem.Allocator;
const utils = @import("utils");
const oom = utils.oom;
const Data = @import("Data.zig");
const Vertex = @import("vertex.zig").Vertex;

pub const Opts = struct {
    vertex: VertexOpts,
    index: IndexOpts,
};
/// Build a XZ plane
pub fn init(alloc: Allocator, opts: Opts) Data {
    return .{
        .indices = indices(alloc, opts.index),
        .vertices = vertices(alloc, opts.vertex),
    };
}

pub const VertexOpts = struct {
    quad_count: usize,
};
pub fn vertices(alloc: Allocator, opts: VertexOpts) []Vertex {
    std.debug.assert(opts.quad_count > 0);

    const side: u32 = @intCast(opts.quad_count + 1);
    const quadsf: f32 = @floatFromInt(opts.quad_count);

    var res = std.ArrayList(Vertex).initCapacity(alloc, side * side) catch oom();

    for (0..side) |z| {
        for (0..side) |x| {
            const xf = (@as(f32, @floatFromInt(x)) / quadsf) * 2 - 1;
            const zf = (@as(f32, @floatFromInt(z)) / quadsf) * 2 - 1;
            res.appendAssumeCapacity(.new(xf, 0, zf));
        }
    }

    return res.toOwnedSlice(alloc) catch oom();
}

pub const IndexOpts = struct {
    quad_count: u32,
};
pub fn indices(alloc: Allocator, opts: IndexOpts) []Data.Index {
    std.debug.assert(opts.quad_count > 0);

    const quads = opts.quad_count;
    const side = quads + 1;
    var res = std.ArrayList(Data.Index).initCapacity(alloc, quads * quads * 6) catch oom();

    for (0..quads) |y| {
        for (0..quads) |x| {
            const i: Data.Index = @intCast(x + y * side);

            res.appendSliceAssumeCapacity(&.{
                i,     i + side, i + 1,
                i + 1, i + side, i + side + 1,
            });
        }
    }

    return res.toOwnedSlice(alloc) catch oom();
}
