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
const MeshCompute = magma.gfx.MeshCompute;
const ui = magma.ui;

alloc: Allocator,
pipeline_fill: magma.Pipeline,
pipeline_line: magma.Pipeline,
orientation: m.Mat4 = .identity,
uniforms: Uniform = .{},
mesh: Mesh,

// UI
shape: Shape = .triangle,

// Cube sphere
cs_quad_count: u32 = QUADS_PER_FACE,
cs_better_spacing: bool = false,

rebuild: bool = false,

const Self = @This();
const QUADS_PER_FACE = 50;

const Shape = enum {
    triangle,
    quad,
    cube,
    cube_sphere,
};
const Facing = enum {
    x,
    y,
    z,
};

const Uniform = extern struct {
    mvp: m.Mat4 = .zero,
    model: m.Mat4 = .zero,
};
const LightUniform = extern struct {
    dir: m.Vec3,
    ambient: f32,
    color: m.Vec3,
    _p: f32 = 0,
};
comptime {
    std.debug.assert(@sizeOf(Uniform) % 16 == 0);
    std.debug.assert(@sizeOf(LightUniform) % 16 == 0);
}

var pipeline_desc: magma.Pipeline.Desc = .{
    .cull_mode = .none,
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

const vert_shader = embed("shapes", .vert);
const frag_shader = embed("shapes", .frag);

fn buildMesh(self: *Self, ctx: Context) Error!void {
    const cmd = try ctx.acquireCmdBuffer();

    const mesh = try switch (self.shape) {
        .triangle => Mesh.init(ctx, cmd, .triangle),
        .cube => Mesh.init(ctx, cmd, .cube),
        .quad => Mesh.init(ctx, cmd, .quad),
        .cube_sphere => Mesh.init(ctx, cmd, .{ .cube_sphere = .{} }),
    };
    errdefer mesh.deinit(ctx);

    try cmd.submit();
    self.mesh = mesh;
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
        .mesh = undefined,
        .rebuild = true,
    };
}

fn update(s: *anyopaque, ctx: Context, _: CmdBuffer, cam: *const Camera, _: Scene.State) Error!void {
    const self: *Self = @ptrCast(@alignCast(s));

    if (self.rebuild) {
        self.rebuild = false;
        try self.buildMesh(ctx);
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
    cmd.pushFragmentUniform(
        0,
        &LightUniform{
            .dir = m.Vec3.new(0, 0.5, 1).normalize(),
            .ambient = 0.05,
            .color = .new(1.0, 0.95, 0.82),
        },
        @sizeOf(LightUniform),
    );
    self.mesh.draw(render_pass);
}

fn drawUi(s: *anyopaque) void {
    const self: *Self = @ptrCast(@alignCast(s));

    var float = ui.floatingWindow(@src(), .{}, .{ .max_size_content = .{ .w = 400, .h = 400 } });
    defer float.deinit();

    float.dragAreaSet(ui.windowHeader(.{ .title = "Floating Window" }));

    var scroll = ui.scrollArea(@src(), .{}, .{ .expand = .both });
    defer scroll.deinit();

    if (ui.dropdownEnum(@src(), Shape, .{ .choice = &self.shape }, .{}, .{})) {
        self.rebuild = true;
    }
}

fn deinit(s: *anyopaque, ctx: Context) void {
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
