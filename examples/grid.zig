const std = @import("std");
const builtin = @import("builtin");
const Io = std.Io;
const magma = @import("magma");

var debug_alloc: std.heap.DebugAllocator(.{}) = .init;

pub const INIT_WIN_WIDTH = 800;
pub const INIT_WIN_HEIGHT = 600;

pub fn main(init: std.process.Init) !void {
    const alloc, const is_debug = gpa: {
        break :gpa switch (builtin.mode) {
            .Debug, .ReleaseSafe => .{ debug_alloc.allocator(), true },
            .ReleaseFast, .ReleaseSmall => .{ std.heap.smp_allocator, false },
        };
    };
    defer if (is_debug) {
        std.debug.assert(debug_alloc.deinit() == .ok);
    };

    var engine = try magma.Engine.init(
        init.io,
        alloc,
        .{},
        .{ .title = "Grid", .width = INIT_WIN_WIDTH, .height = INIT_WIN_HEIGHT },
        .{ .clear_color = .{ .r = 0.09411765, .g = 0.09411765, .b = 0.09411765, .a = 1 } },
    );
    defer engine.deinit();

    var grid_scene = try @import("grid_scene.zig").init(
        alloc,
        engine.ctx,
    );
    var scene = grid_scene.scene();
    defer scene.deinit(alloc, engine.ctx);

    var camera: magma.Camera = .init(INIT_WIN_WIDTH, INIT_WIN_HEIGHT);
    var state: magma.Scene.State = .{};

    while (engine.running) {
        const frame_info = try engine.beginFrame();
        _ = frame_info;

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
        //     if (f.resized) {
        //         camera.resize(f.width, f.height);
        //         // self.scene_state.arcball.resize(@floatFromInt(f.width), @floatFromInt(f.height));
        //     }
        //
        //     // Minimized window: no swapchain texture, so no drawing and no dvui frame
        //     // but events must still be processed (restore, quit...)
        //     const swapchain = f.swapchain orelse {
        //         // self.handleEvents(false, dt);
        //         try renderer.endFrame(f);
        //         continue;
        //     };
        //     _ = swapchain;
        //
        //     // try self.ui.beginFrame(f.cmd, swapchain);
        //     // self.handleEvents(true, dt);
        //     // self.scene_state.arcball.integrateSpin(dt);
        //
        //     // self.uiFrame();
        //
        //     try renderer.renderScene(f, &scene, &camera, scene_state);
        //
        //     // try self.ui.endFrame();
        //     try renderer.endFrame(f);
    }

    // var acc: u64 = 0;
    // var frames: u32 = 0;
    // var last = c.SDL_GetTicksNS();
    // var running = true;
    //
    // var grid_scene = try @import("grid_scene.zig").init(
    //     alloc,
    //     renderer.device,
    //     renderer.color_format,
    //     Renderer.DEPTH_FORMAT,
    // );
    // var scene = grid_scene.scene();
    //
    // while (running) {
    //     const now = c.SDL_GetTicksNS();
    //     const dt = now - last;
    //     last = now;
    //
    //     if (builtin.mode == .debug) {
    //         acc += dt;
    //         frames += 1;
    //
    //         if (acc >= std.time.ns_per_s) {
    //             var buf: [64]u8 = undefined;
    //             const written = std.fmt.bufPrintSentinel(&buf, "Grid - FPS {}", .{frames}, 0) catch utils.oom();
    //             try errify(c.SDL_SetWindowTitle(window, written));
    //
    //             acc = 0;
    //             frames = 0;
    //         }
    //     }
    //
    //     var ev: c.SDL_Event = undefined;
    //     while (c.SDL_PollEvent(&ev)) {
    //         // Always handled by the app, never offered to dvui.
    //         if (ev.type == c.SDL_EVENT_QUIT) {
    //             running = false;
    //             continue;
    //         }
    //
    //         // A button release must always reach app, even if dvui consumes it too
    //         // otherwise a drag could get stuck for example
    //         if (ev.type == c.SDL_EVENT_MOUSE_BUTTON_UP and ev.button.button == c.SDL_BUTTON_MIDDLE) {
    //             // self.scene_state.arcball.end();
    //         }
    //
    //         switch (ev.type) {
    //             c.SDL_EVENT_MOUSE_BUTTON_DOWN => {
    //                 if (ev.button.button == c.SDL_BUTTON_MIDDLE) {
    //                     // self.scene_state.arcball.begin(ev.button.x, ev.button.y);
    //                 }
    //             },
    //             c.SDL_EVENT_MOUSE_MOTION => {
    //                 if ((ev.motion.state & c.SDL_BUTTON_MMASK) != 0) {
    //                     // self.scene_state.arcball.update(ev.motion.x, ev.motion.y, dt);
    //                 }
    //             },
    //             c.SDL_EVENT_MOUSE_WHEEL => camera.zoom(ev.wheel.y),
    //             c.SDL_EVENT_KEY_DOWN => switch (ev.key.key) {
    //                 c.SDLK_Q, c.SDLK_ESCAPE => running = false,
    //                 // c.SDLK_H => dvui.Examples.show_demo_window = !dvui.Examples.show_demo_window,
    //                 c.SDLK_W => scene_state.wireframe = !scene_state.wireframe,
    //                 else => {},
    //             },
    //             else => {},
    //         }
    //     }
    //
    //     // // dvui first, it returns true when the event belongs to a floating window
    //     // if (ui_active and self.ui.handleEvent(ev)) {
    //     //     continue;
    //     // }
    //
    //     const f = try renderer.beginFrame();
    //     if (f.resized) {
    //         camera.resize(f.width, f.height);
    //         // self.scene_state.arcball.resize(@floatFromInt(f.width), @floatFromInt(f.height));
    //     }
    //
    //     // Minimized window: no swapchain texture, so no drawing and no dvui frame
    //     // but events must still be processed (restore, quit...)
    //     const swapchain = f.swapchain orelse {
    //         // self.handleEvents(false, dt);
    //         try renderer.endFrame(f);
    //         continue;
    //     };
    //     _ = swapchain;
    //
    //     // try self.ui.beginFrame(f.cmd, swapchain);
    //     // self.handleEvents(true, dt);
    //     // self.scene_state.arcball.integrateSpin(dt);
    //
    //     // self.uiFrame();
    //
    //     try renderer.renderScene(f, &scene, &camera, scene_state);
    //
    //     // try self.ui.endFrame();
    //     try renderer.endFrame(f);
    // }
}
