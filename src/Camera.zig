const m = @import("math");

pos: m.Vec3,
yaw: f32,
pitch: f32,
pivot: m.Vec3,
dir: m.Vec3,
fov: f32,
distance: f32,
view: m.Mat4,
proj: m.Mat4,
aspect: f32,
vp_h: u32,
dirty: bool,

const Self = @This();
const UP = m.Vec3.unitY;
const near: f32 = 0.1;
const far: f32 = 100;

pub const Opts = struct {
    distance: f32 = 3,
    /// Yaw in degrees
    yaw: f32 = 90,
    /// Pitch in degrees
    pitch: f32 = 20,
    /// Fov in degrees
    fov: f32 = 60,
};
pub fn init(win_w: u32, win_h: u32, opts: Opts) Self {
    var self: Self = .{
        .pos = .zero,
        .yaw = m.d2r(opts.yaw),
        .pitch = m.d2r(opts.pitch),
        .pivot = .zero,
        .dir = .zero,
        .fov = m.d2r(opts.fov),
        .distance = opts.distance,
        .view = .identity,
        .proj = .identity,
        .aspect = 0,
        .vp_h = win_h,
        .dirty = true,
    };
    self.resize(win_w, win_h);

    return self;
}

pub fn mvp(self: *const Self) m.Mat4 {
    return self.view.mul(self.proj);
}

pub fn update(self: *Self) void {
    if (!self.dirty) return;

    self.dirty = false;
    self.orbit();
    self.view = .createLookAt(self.pos, self.pivot, UP);
    self.updateProj();
}

pub fn rotate(self: *Self, yaw: f32, pitch: f32) void {
    self.dirty = true;
    self.yaw += m.d2r(yaw);
    self.pitch += m.d2r(pitch);

    // One degree less to prevent breaking
    const pi2 = 3.14159265359 / 2.0 - 0.018;

    if (self.pitch > pi2) {
        self.pitch = pi2;
    } else if (self.pitch < -pi2) {
        self.pitch = -pi2;
    }
}

pub fn pan(self: *Self, dx: f32, dy: f32) void {
    self.dirty = true;
    const vecs = self.toVec3();

    // Scale pan speed by distance so it feels consistent
    const world_per_pix = 2 * self.distance * @tan(self.fov / 2) / @as(f32, @floatFromInt(self.vp_h));
    self.pivot = self.pivot
        .add(vecs.right.scale(-dx * world_per_pix))
        .add(vecs.up.scale(dy * world_per_pix));
}

pub fn orbit(self: *Self) void {
    // 3D point from Euler angles
    const offset: m.Vec3 = .{
        .x = self.distance * @cos(self.pitch) * @cos(self.yaw),
        .y = self.distance * @sin(self.pitch),
        .z = self.distance * @cos(self.pitch) * @sin(self.yaw),
    };
    self.pos = self.pivot.add(offset);
    self.dir = self.pivot.sub(self.pos).normalize();
}

pub fn zoom(self: *Self, delta: f32) void {
    self.dirty = true;
    // Multiplying by 0.1 makes it logarithmic, and * distance slows down when we get close
    self.distance = @max(0.1, self.distance - delta * self.distance * 0.1);
}

pub fn resize(self: *Self, w: u32, h: u32) void {
    if (w == 0 or h == 0) return;

    self.vp_h = h;
    self.updateAspect(w, h);
    self.updateProj();
}

fn updateProj(self: *Self) void {
    self.proj = .createPerspective(self.fov, self.aspect, near, far);

    // remap depth to [0, 1]
    self.proj.fields[2][2] = -far / (far - near);
    self.proj.fields[3][2] = -(far * near) / (far - near);
}

fn updateAspect(self: *Self, w: u32, h: u32) void {
    const width: f32 = @floatFromInt(w);
    const height: f32 = @floatFromInt(h);
    self.aspect = width / height;
}

fn toVec3(self: Self) struct { right: m.Vec3, up: m.Vec3, forward: m.Vec3 } {
    const forward = self.dir;
    const right = forward.cross(UP).normalize();
    const up = right.cross(forward).normalize();

    return .{
        .right = right,
        .up = up,
        .forward = forward,
    };
}
