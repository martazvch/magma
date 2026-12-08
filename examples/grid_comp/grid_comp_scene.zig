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
const PlaneGen = magma.gfx.PlaneGen;
const ui = magma.ui;

alloc: Allocator,
pipeline_fill: magma.Pipeline,
pipeline_line: magma.Pipeline,
mesh: Mesh,
gen: PlaneGen,
orientation: m.Mat4 = .identity,
uniforms: Uniform = .{},

// UI
quad_count: u32 = QUADS_PER_FACE,
amplitude: f32 = 0.05,
frequency: f32 = 1.5,
rebuild: bool = false,
regen: bool = false,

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
const comp_shader = @embedFile(Shader.codePath("shaders", "grid", .comp));

fn buildMesh(ctx: Context, quad_count: usize) Error!Mesh {
    const cmd = try ctx.acquireCmdBuffer();

    var plane = Plane.init(ctx.alloc, quad_count);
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

    const gen = try PlaneGen.init(ctx, comp_shader);
    errdefer gen.deinit(ctx);

    const cmd = try ctx.acquireCmdBuffer();
    const mesh = try gen.createMesh(ctx, cmd, .{
        .quads = 8,
        .amplitude = 0.05,
        .frequency = 1.5,
    });
    errdefer mesh.deinit(ctx);
    try cmd.submit();

    return .{
        .alloc = ctx.alloc,
        .pipeline_fill = pipeline_fill,
        .pipeline_line = pipeline_line,
        .mesh = mesh,
        .gen = gen,
    };
}

fn settings(self: *const Self) PlaneGen.Settings {
    return .{ .quads = self.quad_count, .amplitude = self.amplitude, .frequency = self.frequency };
}

fn update(s: *anyopaque, ctx: Context, cmd: CmdBuffer, cam: *const Camera, _: Scene.State) Error!void {
    const self: *Self = @ptrCast(@alignCast(s));

    if (self.rebuild) {
        self.rebuild = false;
        self.regen = false;
        const new_mesh = try self.gen.createMesh(ctx, cmd, self.settings());
        self.mesh.deinit(ctx);
        self.mesh = new_mesh;
    } else if (self.regen) {
        self.regen = false;
        try self.gen.dispatch(cmd, self.mesh.vertex, self.settings());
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
        var count: f32 = @floatFromInt(self.quad_count);
        const box = ui.box(@src(), .{ .dir = .horizontal }, .{});
        defer box.deinit();

        ui.label(@src(), "quad count", .{}, .{});
        if (ui.sliderEntry(@src(), "{d}", .{ .value = &count, .min = 1, .max = 100, .interval = 1 }, .{})) {
            self.rebuild = true;
            self.quad_count = @intFromFloat(count);
        }
    }

    if (ui.sliderEntry(@src(), "amplitude: {d:0.3}", .{ .value = &self.amplitude, .min = 0, .max = 0.5, .interval = 0.01 }, .{})) {
        self.regen = true;
    }
    if (ui.sliderEntry(@src(), "frequency: {d:0.1}", .{ .value = &self.frequency, .min = 0.5, .max = 8, .interval = 0.1 }, .{})) {
        self.regen = true;
    }
    // if (ui.sliderEntry(@src(), "water height: {:0.1}", .{ .value = &self.water_height, .min = -1, .max = 1, .interval = 0.01 }, .{})) {}
    // if (ui.sliderEntry(@src(), "rock slant: {:0.1}", .{ .value = &self.rock_slant, .min = 0, .max = 90, .interval = 0.1 }, .{})) {}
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
