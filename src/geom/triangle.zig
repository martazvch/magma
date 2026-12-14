const Data = @import("Data.zig");

/// Builds a triangle in XY plane facing +Z
pub fn init() Data {
    return .{
        .indices = &.{ 0, 1, 2 },
        .vertices = &.{
            .{ .x = 0, .y = 0.5, .nz = 1 },
            .{ .x = -0.5, .y = -0.5, .nz = 1 },
            .{ .x = 0.5, .y = -0.5, .nz = 1 },
        },
    };
}
