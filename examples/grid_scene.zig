const std = @import("std");
const Allocator = std.mem.Allocator;
const c = @import("c");
// const utils = @import("utils.zig");
const magma = @import("magma");
const Context = magma.Context;
const Error = magma.Error;
const gfx = magma.gfx;
const Scene = magma.Scene;
const Camera = magma.Camera;
const m = @import("math");
// const dvui = @import("dvui");
const Plane = magma.geom.Plane;
const Vertex = magma.geom.Vertex;
const Mesh = magma.gfx.Mesh;

alloc: Allocator,
pipeline: gfx.pipeline,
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

// pub fn init(alloc: Allocator, device: *c.SDL_GPUDevice, tex_format: c.SDL_GPUTextureFormat, depth_format: c.SDL_GPUTextureFormat) Error!Self {
pub fn init(alloc: Allocator, ctx: Context) Error!Self {
    var pipeline = try gfx.pipeline.init(alloc, ctx, "grid", .{
        .vert_buffers = &.{
            .{ .slot = 0, .pitch = @sizeOf(Vertex), .input_rate = .vertex },
        },
        .attrs = &.{
            .{ .buffer_slot = 0, .location = 0, .format = .float3, .offset = 0 },
            .{ .buffer_slot = 0, .location = 1, .format = .float3, .offset = 3 * @sizeOf(f32) },
        },
    });
    errdefer pipeline.deinit(ctx);

    // Copy
    // const cmd = try errify(c.SDL_AcquireGPUCommandBuffer(device));
    const cmd = try ctx.acquireCmdBuffer();

    var plane = Plane.init(alloc, QUADS_PER_FACE);
    defer plane.deinit(alloc);

    var mesh = try Mesh.create(ctx, cmd, plane.vertices, plane.indices);
    errdefer mesh.deinit(ctx);

    try cmd.submit();
    // try errify(c.SDL_SubmitGPUCommandBuffer(cmd));

    return .{
        .alloc = alloc,
        .pipeline = pipeline,
        .mesh = mesh,
    };
}

fn update(s: *anyopaque, _: *c.SDL_GPUDevice, _: *c.SDL_GPUCommandBuffer, cam: *const Camera, _: Scene.State) Error!void {
    const self: *Self = @ptrCast(@alignCast(s));

    if (self.dirty) {
        self.dirty = false;
    }

    self.uniforms = .{
        .mvp = self.orientation.mul(cam.view.mul(cam.proj)),
        .model = self.orientation,
    };
}

fn draw(s: *anyopaque, render_pass: *c.SDL_GPURenderPass, cmd: *c.SDL_GPUCommandBuffer, config: Scene.State) Error!void {
    const self: *Self = @ptrCast(@alignCast(s));

    if (config.wireframe) {
        c.SDL_BindGPUGraphicsPipeline(render_pass, self.pipelines.line);
    } else {
        c.SDL_BindGPUGraphicsPipeline(render_pass, self.pipelines.fill);
    }

    c.SDL_PushGPUVertexUniformData(cmd, 0, &self.uniforms, @sizeOf(Uniform));
    self.mesh.draw(render_pass);
}

fn drawUi(_: *anyopaque) void {
    // const self: *Self = @ptrCast(@alignCast(s));

    // var float = dvui.floatingWindow(@src(), .{}, .{ .max_size_content = .{ .w = 400, .h = 400 } });
    // defer float.deinit();
    //
    // float.dragAreaSet(dvui.windowHeader(.{ .title = "Floating Window" }));
    //
    // var scroll = dvui.scrollArea(@src(), .{}, .{ .expand = .both });
    // defer scroll.deinit();
}

fn deinit(s: *anyopaque, alloc: Allocator, device: *c.SDL_GPUDevice) void {
    const self: *Self = @ptrCast(@alignCast(s));

    self.mesh.deinit(device);
    self.pipelines.deinit(device);
    alloc.destroy(self);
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
