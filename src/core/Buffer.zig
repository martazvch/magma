const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");

ptr: *c.SDL_GPUBuffer,

const Self = @This();

pub const Usage = packed struct {
    vertex: bool = false,
    index: bool = false,
    indirect: bool = false,
    graphics_storage_read: bool = false,
    compute_storage_read: bool = false,
    compute_storage_write: bool = false,
    _pad: u26 = 0,
};

pub fn init(ctx: Context, size: u32, usage: Usage) Error!Self {
    const buffer = try errify(c.SDL_CreateGPUBuffer(ctx.device.ptr, &c.SDL_GPUBufferCreateInfo{
        .size = size,
        .usage = @bitCast(usage),
        .props = 0,
    }));

    return .{
        .ptr = buffer,
    };
}

pub fn deinit(self: Self, ctx: Context) void {
    c.SDL_ReleaseGPUBuffer(ctx.device.ptr, self.ptr);
}
