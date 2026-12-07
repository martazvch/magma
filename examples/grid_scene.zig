const std = @import("std");
const Allocator = std.mem.Allocator;
// const utils = @import("utils.zig");
const magma = @import("magma");
const CmdBuffer = magma.CmdBuffer;
const RenderPass = magma.RenderPass;
const Context = magma.Context;
const Error = magma.Error;
const Scene = magma.Scene;
const Camera = magma.Camera;
const m = @import("math");
// const dvui = @import("dvui");
const Plane = magma.geom.Plane;
const Vertex = magma.geom.Vertex;
const Mesh = magma.gfx.Mesh;
const ui = magma.ui;

alloc: Allocator,
pipeline_fill: magma.Pipeline,
pipeline_line: magma.Pipeline,
mesh: Mesh,
orientation: m.Mat4 = .identity,
spin: m.Vec3 = .zero,
uniforms: Uniform = .{},

// UI
dirty: bool = false,

const Self = @This();
const QUADS_PER_FACE = 8;

const Uniform = extern struct {
    mvp: m.Mat4 = .zero,
    model: m.Mat4 = .zero,
};
comptime {
    std.debug.assert(@sizeOf(Uniform) % 16 == 0);
}

var pipeline_desc: magma.Pipeline.Desc = .{
    .vert_buffers = &.{
        .{ .slot = 0, .pitch = @sizeOf(Vertex), .input_rate = .vertex },
    },
    .attrs = &.{
        .{ .buffer_slot = 0, .location = 0, .format = .float3, .offset = 0 },
        .{ .buffer_slot = 0, .location = 1, .format = .float3, .offset = 3 * @sizeOf(f32) },
    },
};

pub fn init(alloc: Allocator, ctx: Context) Error!Self {
    var pipeline_fill = try magma.Pipeline.init(alloc, ctx, "grid", pipeline_desc);
    errdefer pipeline_fill.deinit(ctx);

    pipeline_desc.fill_mode = .line;
    var pipeline_line = try magma.Pipeline.init(alloc, ctx, "grid", pipeline_desc);
    errdefer pipeline_line.deinit(ctx);

    // Copy
    const cmd = try ctx.acquireCmdBuffer();

    var plane = Plane.init(alloc, QUADS_PER_FACE);
    defer plane.deinit(alloc);

    var mesh = try Mesh.create(ctx, cmd, plane.vertices, plane.indices);
    errdefer mesh.deinit(ctx);

    try cmd.submit();

    return .{
        .alloc = alloc,
        .pipeline_fill = pipeline_fill,
        .pipeline_line = pipeline_line,
        .mesh = mesh,
    };
}

fn update(s: *anyopaque, _: Context, _: CmdBuffer, cam: *const Camera, _: Scene.State) Error!void {
    const self: *Self = @ptrCast(@alignCast(s));

    if (self.dirty) {
        self.dirty = false;
    }

    self.uniforms = .{
        .mvp = self.orientation.mul(cam.view.mul(cam.proj)),
        .model = self.orientation,
    };
}

fn draw(s: *anyopaque, cmd: CmdBuffer, render_pass: RenderPass, state: Scene.State) Error!void {
    const self: *Self = @ptrCast(@alignCast(s));

    if (state.wireframe) {
        render_pass.bindPipeline(self.pipeline_line);
    } else {
        render_pass.bindPipeline(self.pipeline_fill);
    }

    cmd.pushVertexUniform(0, &self.uniforms, @intCast(@sizeOf(Uniform)));
    self.mesh.draw(render_pass);
}

fn drawUi(s: *anyopaque) void {
    const self: *Self = @ptrCast(@alignCast(s));
    _ = self; // autofix

    var float = ui.floatingWindow(@src(), .{}, .{ .max_size_content = .{ .w = 400, .h = 400 } });
    defer float.deinit();

    float.dragAreaSet(ui.windowHeader(.{ .title = "Floating Window" }));

    var scroll = ui.scrollArea(@src(), .{}, .{ .expand = .both });
    defer scroll.deinit();
}

fn deinit(s: *anyopaque, _: Allocator, ctx: Context) void {
    const self: *Self = @ptrCast(@alignCast(s));

    self.mesh.deinit(ctx);
    self.pipeline_line.deinit(ctx);
    self.pipeline_fill.deinit(ctx);
}

pub fn scene(self: *Self) Scene {
    return .{
        .ptr = self,
        .vtable = &.{
            .update = update,
            .draw = draw,
            .drawUi = drawUi,
            .deinit = deinit,
        },
    };
}
