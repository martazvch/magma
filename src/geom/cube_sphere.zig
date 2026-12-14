const std = @import("std");
const Allocator = std.mem.Allocator;
const m = @import("math");
const utils = @import("utils");
const oom = utils.oom;
const Data = @import("Data.zig");
const Vertex = @import("vertex.zig").Vertex;

pub const Opts = struct {
    quad_count: u32 = 20,
    /// More uniform areas, otherwise points are pinched around corners
    nowell_mapping: bool = true,
};
pub fn init(alloc: Allocator, opts: Opts) Data {
    return .{
        .vertices = vertices(alloc, opts),
        .indices = indices(alloc, opts),
    };
}

pub fn vertices(alloc: Allocator, opts: Opts) []Vertex {
    std.debug.assert(opts.quad_count > 0);

    const side: u32 = @intCast(opts.quad_count + 1);
    const quadsf: f32 = @floatFromInt(opts.quad_count);
    var res = std.ArrayList(Vertex).initCapacity(alloc, side * side * 6) catch oom();

    for (0..6) |face| {
        const axes = faceAxes(face);

        for (0..side) |y| {
            for (0..side) |x| {
                // Maps value to [-1, 1]
                const xf = (@as(f32, @floatFromInt(x)) / quadsf) * 2 - 1;
                const yf = (@as(f32, @floatFromInt(y)) / quadsf) * 2 - 1;
                // Maps value to [-0.5, 0.5]
                const cube_pos = axes.n.add(axes.u.scale(xf)).add(axes.v.scale(yf));
                const pos = cubeToSphere(cube_pos, opts.nowell_mapping);
                const n = pos.normalize();
                res.appendAssumeCapacity(.{
                    .x = pos.x,
                    .y = pos.y,
                    .z = pos.z,
                    .nx = n.x,
                    .ny = n.y,
                    .nz = n.z,
                });
            }
        }
    }

    return res.toOwnedSlice(alloc) catch oom();
}

const NORMALS: [6]m.Vec3 = .{
    .new(0, 0, -1), // -Z
    .new(1, 0, 0), // +X
    .new(0, -1, 0), // -Y
    .new(0, 0, 1), // +Z
    .new(-1, 0, 0), // -X
    .new(0, 1, 0), // +Y
};

fn faceAxes(face: usize) struct { n: m.Vec3, u: m.Vec3, v: m.Vec3 } {
    const n = NORMALS[face];
    // Moves the non-zero component to another slot, rotating vector 90°
    const u = n.swizzle("yzx");
    // Gets the third axis
    const v = n.cross(u);

    return .{
        .n = n,
        .u = u,
        .v = v,
    };
}

fn cubeToSphere(p: m.Vec3, nowell: bool) m.Vec3 {
    if (nowell) {
        const x2 = p.x * p.x;
        const y2 = p.y * p.y;
        const z2 = p.z * p.z;

        return m.Vec3.new(
            p.x * @sqrt(1.0 - (y2 + z2) / 2.0 + (y2 * z2) / 3.0),
            p.y * @sqrt(1.0 - (x2 + z2) / 2.0 + (x2 * z2) / 3.0),
            p.z * @sqrt(1.0 - (x2 + y2) / 2.0 + (x2 * y2) / 3.0),
        );
    }

    return p.normalize();
}

pub fn indices(alloc: Allocator, opts: Opts) []Data.Index {
    std.debug.assert(opts.quad_count > 0);

    const quads = opts.quad_count;
    const side = quads + 1;
    const s: u32 = @intCast(side);

    var res = std.ArrayList(Data.Index).initCapacity(alloc, quads * quads * 6 * 6) catch oom();

    for (0..6) |face| {
        const vbase = face * side * side;

        for (0..quads) |y| {
            for (0..quads) |x| {
                const i: u32 = @intCast(vbase + y * side + x);
                res.appendSliceAssumeCapacity(&.{
                    i,     i + 1,     i + s,
                    i + 1, i + s + 1, i + s,
                });
            }
        }
    }

    return res.toOwnedSlice(alloc) catch oom();
}
