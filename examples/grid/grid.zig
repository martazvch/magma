const std = @import("std");
const magma = @import("magma");

pub const INIT_WIN_WIDTH = 800;
pub const INIT_WIN_HEIGHT = 600;

pub fn main(init: std.process.Init) !void {
    var engine = try magma.Engine.init(
        init.io,
        init.gpa,
        .{},
        .{ .title = "Grid", .width = INIT_WIN_WIDTH, .height = INIT_WIN_HEIGHT },
        .{ .clear_color = .{ .r = 0.094, .g = 0.094, .b = 0.094, .a = 1 } },
    );
    defer engine.deinit();

    var grid_scene = try @import("grid_scene.zig").init(engine.ctx);
    var scene = grid_scene.scene();
    defer scene.deinit(engine.ctx);

    var state: magma.Scene.State = .{};
    var camera: magma.Camera = .init(
        INIT_WIN_WIDTH,
        INIT_WIN_HEIGHT,
        .{ .distance = 2.5, .pitch = 45 },
    );

    while (engine.running) {
        const frame = try engine.beginFrame();
        try engine.ctx.window.setTitle("Grid - dt: {}", .{frame.dt});

        while (engine.pollEvent()) |ev| {
            switch (ev) {
                .key_down => |key| {
                    if (key.key == .w) {
                        state.wireframe = !state.wireframe;
                    }
                },
                else => {},
            }
        }

        try engine.renderScene(&scene, &camera, state);
        try engine.endFrame();
    }
}
