const c = @import("c");
const utils = @import("utils");
const errify = utils.errify;
const Error = utils.Error;
const Context = @import("Context.zig");

width: u32,
height: u32,
texture: *c.SDL_GPUTexture,

const Self = @This();

pub const Info = struct {
    width: u32,
    height: u32,
    type: Type = .@"2d",
    format: Format = .d32_float,
    usage: Usage = .color_target,
    sample_count: SampleCount = .@"1",
};

pub const Type = enum(c_uint) {
    @"2d",
    @"3d" = 2,
};

pub const Format = enum(c_uint) {
    d32_float = 60,
};

pub const Usage = enum(u32) {
    sampler = 1,
    color_target = 2,
    depth_stencil_target = 4,
};

pub const SampleCount = enum(c_uint) {
    @"1",
    @"2",
    @"4",
    @"8",
};

pub fn create(ctx: Context, info: Info) Error!Self {
    const texture = try errify(c.SDL_CreateGPUTexture(ctx.device, &.{
        .type = @backingInt(info.type),
        .format = @backingInt(info.format),
        .usage = @backingInt(info.usage),
        .width = info.width,
        .height = info.height,
        .layer_count_or_depth = 1,
        .num_levels = 1,
        .sample_count = @backingInt(info.sample_count),
        .props = 0,
    }));

    return .{
        .width = info.width,
        .height = info.height,
        .texture = texture,
    };
}

pub fn destroy(self: Self, ctx: Context) void {
    c.SDL_ReleaseGPUTexture(ctx.device, self.texture);
}
