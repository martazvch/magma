const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");

ptr: *c.SDL_GPUTransferBuffer,

const Self = @This();

pub fn init(ctx: Context, size: u32) Error!Self {
    const buf = try errify(c.SDL_CreateGPUTransferBuffer(ctx.device.ptr, &.{
        .size = size,
        .usage = c.SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD,
        .props = 0,
    }));

    return .{
        .ptr = buf,
    };
}

pub fn deinit(self: Self, ctx: Context) void {
    c.SDL_ReleaseGPUTransferBuffer(ctx.device.ptr, self.ptr);
}

pub fn map(self: Self, ctx: Context, cycle: bool) Error![*]u8 {
    return @ptrCast(@alignCast(
        try errify(c.SDL_MapGPUTransferBuffer(ctx.device.ptr, self.ptr, cycle)),
    ));
}

pub fn unmap(self: Self, ctx: Context) void {
    c.SDL_UnmapGPUTransferBuffer(ctx.device.ptr, self.ptr);
}
