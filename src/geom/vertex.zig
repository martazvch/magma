pub const Vertex = extern struct {
    x: f32 = 0,
    y: f32 = 0,
    z: f32 = 0,
    nx: f32 = 0,
    ny: f32 = 0,
    nz: f32 = 0,

    pub fn new(x: f32, y: f32, z: f32) Vertex {
        return .{ .x = x, .y = y, .z = z, .nx = 0, .ny = 0, .nz = 0 };
    }
};
