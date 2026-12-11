x: u32,
y: u32 = 1,
z: u32 = 1,

const Self = @This();

pub const Grid = struct {
    quads: u32,

    pub fn init(quads: u32) Grid {
        return .{ .quads = quads };
    }

    pub fn side(self: Grid) u32 {
        return self.quads + 1;
    }

    pub fn vertexCount(self: Grid) u32 {
        const s = self.side();
        return s * s;
    }

    pub fn dispatch(self: Grid) Self {
        const s = self.side();
        return .{ .x = s, .y = s };
    }
};
