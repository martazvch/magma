const std = @import("std");
const Allocator = std.mem.Allocator;
const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const oom = utils.oom;
const Error = utils.Error;
const Mesh = @import("Mesh.zig");
const Context = @import("../core/Context.zig");
const CmdBuffer = @import("../core/CmdBuffer.zig");
const Buffer = @import("../core/Buffer.zig");
const ComputePipeline = @import("../core/ComputePipeline.zig");
const RenderPass = @import("../core/RenderPass.zig");
const Dispatch = @import("../core/Dispatch.zig");
const geom = @import("../geom/geom.zig");
const Vertex = geom.Vertex;
const Plane = geom.Plane;
const Index = geom.Data.Index;

pipeline: ComputePipeline,
uniform_size: usize,
mesh: Mesh,
dispatch: Dispatch,
generated: bool = false,

const Self = @This();

pub fn init(
    ctx: Context,
    code: []const u8,
    uniform_size: usize,
    desc: ComputePipeline.Desc,
) Error!Self {
    return .{
        .pipeline = try .init(ctx, code, desc),
        .uniform_size = uniform_size,
        .mesh = undefined,
        .dispatch = undefined,
    };
}

pub fn deinit(self: Self, ctx: Context) void {
    if (self.generated) {
        self.mesh.deinit(ctx);
    }
    self.pipeline.deinit(ctx);
}

pub const Kind = union(enum) {
    plane: Plane.IndexOpts,
    any: Data,

    pub const Data = struct {
        indices: []const Index,
        vertex_count: u32,
        dispatch: Dispatch,
    };

    /// Gets the data and returns if data is owned, allowing memory deallocation
    pub fn getData(self: Kind, alloc: Allocator) struct { Data, bool } {
        return switch (self) {
            .plane => |opts| plane: {
                const grid = Dispatch.Grid.init(opts.quad_count);

                break :plane .{
                    .{
                        .indices = Plane.indices(alloc, opts),
                        .vertex_count = grid.vertexCount(),
                        .dispatch = grid.dispatch(),
                    },
                    true,
                };
            },
            .any => |data| .{ data, false },
        };
    }
};

pub fn generate(
    self: *Self,
    ctx: Context,
    cmd: CmdBuffer,
    kind: Kind,
    uniform_data: *const anyopaque,
) Error!void {
    const data, const owned = kind.getData(ctx.alloc);
    defer if (owned) {
        ctx.alloc.free(data.indices);
    };
    self.dispatch = data.dispatch;
    std.debug.assert(data.vertex_count > 0);

    const vertex = try Buffer.init(
        ctx,
        data.vertex_count * @sizeOf(Vertex),
        .{ .vertex = true, .compute_storage_write = true },
    );
    errdefer vertex.deinit(ctx);

    const index = try Buffer.init(
        ctx,
        @intCast(@sizeOf(Index) * data.indices.len),
        .{ .index = true },
    );
    errdefer index.deinit(ctx);

    try cmd.upload(ctx, &.{
        .{ .dst = index, .bytes = std.mem.sliceAsBytes(data.indices) },
    });

    if (self.generated) {
        self.mesh.deinit(ctx);
    }

    self.mesh = .{
        .vertex = vertex,
        .index = index,
        .vertex_count = data.vertex_count,
        .index_count = @intCast(data.indices.len),
    };
    self.generated = true;

    try self.run(cmd, uniform_data);
}

pub fn run(self: Self, cmd: CmdBuffer, uniform_data: *const anyopaque) Error!void {
    if (!self.generated) {
        utils.log.err("Trying to dispatch compute shader for an ungenerated mesh", .{});
        return error.MagmaError;
    }

    try self.pipeline.dispatch(
        cmd,
        &.{.init(self.mesh.vertex, false)},
        uniform_data,
        self.uniform_size,
        self.dispatch,
    );
}

pub fn draw(self: Self, pass: RenderPass) void {
    self.mesh.draw(pass);
}
