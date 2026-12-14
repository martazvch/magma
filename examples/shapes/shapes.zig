const std = @import("std");
const magma = @import("magma");

pub const INIT_WIN_WIDTH = 800;
pub const INIT_WIN_HEIGHT = 600;

pub fn main(init: std.process.Init) !void {
    var engine = try magma.Engine.init(
        init.io,
        init.gpa,
        .{},
        .{ .title = "Cube sphere", .width = INIT_WIN_WIDTH, .height = INIT_WIN_HEIGHT },
        .{ .clear_color = .{ .r = 0.094, .g = 0.094, .b = 0.094, .a = 1 } },
    );
    defer engine.deinit();

    var terrain_scene = try @import("shapes_scene.zig").init(engine.ctx);
    var scene = terrain_scene.scene();
    defer scene.deinit(engine.ctx);

    var state: magma.Scene.State = .{};
    var camera_ctrl: magma.CameraController = .init(INIT_WIN_WIDTH, INIT_WIN_HEIGHT, .{});

    while (engine.running) {
        const frame_info = try engine.beginFrame();
        try engine.ctx.window.setTitle("Cube sphere - dt: {}", .{frame_info.dt});
        camera_ctrl.resize(frame_info.info);

        while (engine.pollEvent()) |ev| {
            if (camera_ctrl.handleEvent(ev)) {
                continue;
            }

            switch (ev) {
                .key_down => |key| {
                    if (key.key == .w) {
                        state.wireframe = !state.wireframe;
                    }
                },
                else => {},
            }
        }

        try engine.renderScene(&scene, camera_ctrl.getUpdated(), state);
        try engine.endFrame();
    }
}
