const std = @import("std");
const Allocator = std.mem.Allocator;
const magma = @import("magma");
const CmdBuffer = magma.CmdBuffer;
const RenderPass = magma.RenderPass;
const Context = magma.Context;
const Error = magma.Error;
const Scene = magma.Scene;
const Shader = magma.Shader;
const Camera = magma.Camera;
const m = @import("math");
const Plane = magma.geom.Plane;
const Vertex = magma.geom.Vertex;
const Mesh = magma.gfx.Mesh;
const ui = magma.ui;

alloc: Allocator,
pipeline_fill: magma.Pipeline,
pipeline_line: magma.Pipeline,
mesh: Mesh,
orientation: m.Mat4 = .identity,
uniforms: Uniform = .{},

// UI
quads_count: u32 = QUADS_PER_FACE,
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

fn embed(comptime name: []const u8, comptime stage: Shader.Stage) Shader.Source {
    return .{
        .code = @embedFile(Shader.codePath("shaders", name, stage)),
        .meta = @embedFile(Shader.metaPath("shaders", name, stage)),
    };
}

const vert_shader = embed("grid", .vert);
const frag_shader = embed("grid", .frag);

fn buildMesh(ctx: Context, quads_count: usize) Error!Mesh {
    const cmd = try ctx.acquireCmdBuffer();

    var plane = Plane.init(ctx.alloc, quads_count);
    defer plane.deinit(ctx.alloc);

    var mesh = try Mesh.create(ctx, cmd, plane.vertices, plane.indices);
    errdefer mesh.deinit(ctx);

    try cmd.submit();
    return mesh;
}

pub fn init(ctx: Context) Error!Self {
    var pipeline_fill = try magma.Pipeline.init(ctx, vert_shader, frag_shader, pipeline_desc);
    errdefer pipeline_fill.deinit(ctx);

    pipeline_desc.fill_mode = .line;
    var pipeline_line = try magma.Pipeline.init(ctx, vert_shader, frag_shader, pipeline_desc);
    errdefer pipeline_line.deinit(ctx);

    return .{
        .alloc = ctx.alloc,
        .pipeline_fill = pipeline_fill,
        .pipeline_line = pipeline_line,
        .mesh = try buildMesh(ctx, QUADS_PER_FACE),
    };
}

fn update(s: *anyopaque, ctx: Context, _: CmdBuffer, cam: *const Camera, _: Scene.State) Error!void {
    const self: *Self = @ptrCast(@alignCast(s));

    if (self.dirty) {
        const new = try buildMesh(ctx, self.quads_count);
        self.mesh.deinit(ctx);
        self.mesh = new;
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

    var float = ui.floatingWindow(@src(), .{}, .{ .max_size_content = .{ .w = 400, .h = 400 } });
    defer float.deinit();

    float.dragAreaSet(ui.windowHeader(.{ .title = "Floating Window" }));

    var scroll = ui.scrollArea(@src(), .{}, .{ .expand = .both });
    defer scroll.deinit();

    {
        var count: f32 = @floatFromInt(self.quads_count);
        const box = ui.box(@src(), .{ .dir = .horizontal }, .{});
        defer box.deinit();

        ui.label(@src(), "quad count", .{}, .{});
        if (ui.sliderEntry(@src(), "{d}", .{ .value = &count, .min = 1, .max = 100, .interval = 1 }, .{})) {
            self.dirty = true;
            self.quads_count = @intFromFloat(count);
        }
    }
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
