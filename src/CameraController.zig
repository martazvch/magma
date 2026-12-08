const Camera = @import("Camera.zig");
const Event = @import("core/event.zig").Event;
const FrameInfo = @import("core/Renderer.zig").FrameInfo;

camera: Camera,
shift: bool = false,
rotate_speed: f32 = 0.1,
pan_speed: f32 = 0.1,

const Self = @This();

pub fn init(width: u32, height: u32, opts: Camera.Opts) Self {
    return .{
        .camera = .init(width, height, opts),
    };
}

/// Updates the camera state and returns a pointer to it
pub fn getUpdated(self: *Self) *Camera {
    self.camera.update();
    return &self.camera;
}

pub fn resize(self: *Self, frame_info: FrameInfo) void {
    if (!frame_info.resized) return;
    if (frame_info.width == 0 or frame_info.height == 0) return;

    self.camera.resize(frame_info.width, frame_info.height);
}

pub fn handleEvent(self: *Self, ev: Event) bool {
    switch (ev) {
        .key_down => |k| {
            if (k.key == .left_shift or k.key == .right_shift) {
                self.shift = true;
                return true;
            }
        },
        .key_up => |k| {
            if (k.key == .left_shift or k.key == .right_shift) {
                self.shift = false;
                return true;
            }
        },
        .mouse_motion => |mm| {
            if (mm.state.middle) {
                const dx = mm.dx * self.rotate_speed;
                const dy = mm.dy * self.rotate_speed;

                if (self.shift) {
                    self.camera.pan(dx, dy);
                } else {
                    self.camera.rotate(dx, dy);
                }
                return true;
            }
        },
        .mouse_wheel => |mw| {
            self.camera.zoom(mw.dy);
            return true;
        },
        else => {},
    }

    return false;
}
