const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;

buffer: *c.SDL_GPUBuffer,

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

pub fn init(device: *c.SDL_GPUDevice, size: u32, usage: Usage) Error!Self {
    const buffer = try errify(c.SDL_CreateGPUBuffer(device, &c.SDL_GPUBufferCreateInfo{
        .size = size,
        .usage = @bitCast(usage),
        .props = 0,
    }));

    return .{
        .buffer = buffer,
    };
}

pub fn deinit(self: *const Self, device: *c.SDL_GPUDevice) void {
    c.SDL_ReleaseGPUBuffer(device, self.buffer);
}
