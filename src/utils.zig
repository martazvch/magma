const c = @import("c");
const std = @import("std");
pub const SdlError = error{SdlError};
pub const UiError = error{ UiInit, UiFrame };
pub const MagmaError = error{MagmaError};
pub const Error = MagmaError || SdlError || UiError;

pub const log = std.log.scoped(.magma);

pub fn oom() noreturn {
    @panic("OOM");
}

/// Converts the return value of an SDL function to an error union.
pub inline fn errify(value: anytype) error{SdlError}!switch (@typeInfo(@TypeOf(value))) {
    .bool => void,
    .pointer, .optional => @TypeOf(value.?),
    .int => |info| switch (info.signedness) {
        .signed => @TypeOf(@max(0, value)),
        .unsigned => @TypeOf(value),
    },
    else => @compileError("unerrifiable type: " ++ @typeName(@TypeOf(value))),
} {
    errdefer log.err("SDL error: {s}", .{c.SDL_GetError()});

    return switch (@typeInfo(@TypeOf(value))) {
        .bool => if (!value) error.SdlError,
        .pointer, .optional => value orelse error.SdlError,
        .int => |info| switch (info.signedness) {
            .signed => if (value >= 0) @max(0, value) else error.SdlError,
            .unsigned => if (value != 0) value else error.SdlError,
        },
        else => comptime unreachable,
    };
}
