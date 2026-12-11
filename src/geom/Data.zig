const std = @import("std");
const Allocator = std.mem.Allocator;
const Vertex = @import("vertex.zig").Vertex;

indices: []const Index,
vertices: []const Vertex,

const Self = @This();
pub const Index = u32;

pub fn deinit(self: Self, alloc: Allocator) void {
    alloc.free(self.vertices);
    alloc.free(self.indices);
}

pub fn size(self: Self) usize {
    return self.vertices.len * @sizeOf(Vertex) + self.indices.len * @sizeOf(Index);
}
