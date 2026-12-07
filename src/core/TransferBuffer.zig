const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;

buf: *c.SDL_GPUTransferBuffer,

const Self = @This();

pub fn init(device: *c.SDL_GPUDevice, size: u32) Error!Self {
    const buf = try errify(c.SDL_CreateGPUTransferBuffer(device, &.{
        .size = size,
        .usage = c.SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD,
        .props = 0,
    }));

    return .{
        .buf = buf,
    };
}

pub fn deinit(self: *const Self, device: *c.SDL_GPUDevice) void {
    c.SDL_ReleaseGPUTransferBuffer(device, self.buf);
}

pub fn map(self: Self, device: *c.SDL_GPUDevice, cycle: bool) Error![*]u8 {
    return @ptrCast(@alignCast(
        try errify(c.SDL_MapGPUTransferBuffer(device, self.buf, cycle)),
    ));
}

pub fn unmap(self: Self, device: *c.SDL_GPUDevice) void {
    c.SDL_UnmapGPUTransferBuffer(device, self.buf);
}
