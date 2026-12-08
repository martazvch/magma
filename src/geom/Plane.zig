const std = @import("std");
const Allocator = std.mem.Allocator;
const utils = @import("utils");
const oom = utils.oom;
const Vertex = @import("vertex.zig").Vertex;

vertices: []const Vertex,
indices: []const u32,

const Self = @This();

/// Build a XZ plane
pub fn init(alloc: Allocator, quads: usize) Self {
    std.debug.assert(quads >= 1);

    const side: u32 = @intCast(quads + 1);
    const quadsf: f32 = @floatFromInt(quads);

    var vertices = std.ArrayList(Vertex).initCapacity(alloc, side * side) catch oom();
    var indices = std.ArrayList(u32).initCapacity(alloc, quads * quads * 6) catch oom();

    for (0..side) |z| {
        for (0..side) |x| {
            const xf = (@as(f32, @floatFromInt(x)) / quadsf) * 2 - 1;
            const zf = (@as(f32, @floatFromInt(z)) / quadsf) * 2 - 1;
            vertices.appendAssumeCapacity(.new(xf, 0, zf));
        }
    }

    for (0..quads) |y| {
        for (0..quads) |x| {
            const i: u32 = @intCast(x + y * side);

            indices.appendSliceAssumeCapacity(&.{
                i,     i + side, i + 1,
                i + 1, i + side, i + side + 1,
            });
        }
    }

    return .{
        .vertices = vertices.toOwnedSlice(alloc) catch oom(),
        .indices = indices.toOwnedSlice(alloc) catch oom(),
    };
}

pub fn deinit(self: *Self, alloc: Allocator) void {
    alloc.free(self.vertices);
    alloc.free(self.indices);
}
