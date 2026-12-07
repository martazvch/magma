const std = @import("std");
const Allocator = std.mem.Allocator;
const builtin = @import("builtin");
const c = @import("c");
const utils = @import("utils");
const Device = @import("Device.zig");
const errify = utils.errify;
const Error = utils.Error;

vert: *c.SDL_GPUShader,
frag: *c.SDL_GPUShader,

const Self = @This();

pub const FORMAT = switch (builtin.os.tag) {
    .linux => c.SDL_GPU_SHADERFORMAT_SPIRV,
    .macos => c.SDL_GPU_SHADERFORMAT_MSL,
    .windows => c.SDL_GPU_SHADERFORMAT_DXIL,
    else => |os| @compileError("unsupported OS: " ++ os),
};

const extension = switch (builtin.os.tag) {
    .linux => "spv",
    .macos => "msl",
    .windows => "dxil",
    else => @compileError("OS not supported"),
};

pub const ENTRY_POINT = if (builtin.os.tag == .macos) "main0" else "main";

/// Embedded shader bytes (caller does @embedFile, so paths resolve relative to caller)
pub const Source = struct {
    code: []const u8,
    /// JSON metadata emitted by shadercross
    meta: []const u8,
};

/// Comptime paths for the current OS/format. Use these with @embedFile at the call site.
pub fn codePath(comptime dir: []const u8, comptime name: []const u8, comptime stage: Stage) []const u8 {
    return dir ++ "/" ++ extension ++ "/" ++ name ++ "." ++ @tagName(stage) ++ "." ++ extension;
}

pub fn metaPath(comptime dir: []const u8, comptime name: []const u8, comptime stage: Stage) []const u8 {
    return dir ++ "/json/" ++ name ++ "." ++ @tagName(stage) ++ ".json";
}

/// Path must be the path to shader folder, containing src/, msl/, dxil/, spv/ folders
/// After, you must give the name of the shader you want to use
/// This is done like this to automatically detect correct file extensions based on OS and stage
pub fn init(device: Device, alloc: Allocator, vert_src: Source, frag_src: Source) Error!Self {
    const vert = try createShader(device.ptr, alloc, vert_src, .vert);
    errdefer c.SDL_ReleaseGPUShader(device.ptr, vert);

    return .{
        .vert = vert,
        .frag = try createShader(device.ptr, alloc, frag_src, .frag),
    };
}

pub fn deinit(self: *Self, device: Device) void {
    c.SDL_ReleaseGPUShader(device.ptr, self.vert);
    c.SDL_ReleaseGPUShader(device.ptr, self.frag);
}

pub const Stage = enum {
    vert,
    frag,
};
const ShaderInfo = struct {
    samplers: u32,
    storage_textures: u32,
    storage_buffers: u32,
    uniform_buffers: u32,
    inputs: []const Layout,
    outputs: []const Layout,

    const Layout = struct {
        name: []const u8,
        type: []const u8,
        location: u32,
    };
};

fn createShader(device: *c.SDL_GPUDevice, alloc: Allocator, src: Source, stage: Stage) Error!*c.SDL_GPUShader {
    const info = std.json.parseFromSlice(
        ShaderInfo,
        alloc,
        src.meta,
        .{ .allocate = .alloc_if_needed },
    ) catch {
        utils.log.err("Invalid {t} shader metadata", .{stage});
        return error.MagmaError;
    };
    defer info.deinit();

    var shader_info: c.SDL_GPUShaderCreateInfo = .{
        .code = src.code.ptr,
        .code_size = src.code.len,
        .entrypoint = ENTRY_POINT,
        .format = FORMAT,
        .stage = if (stage == .vert) c.SDL_GPU_SHADERSTAGE_VERTEX else c.SDL_GPU_SHADERSTAGE_FRAGMENT,
        .num_samplers = info.value.samplers,
        .num_storage_buffers = info.value.storage_buffers,
        .num_storage_textures = info.value.storage_textures,
        .num_uniform_buffers = info.value.uniform_buffers,
        .props = 0,
    };

    return errify(c.SDL_CreateGPUShader(device, &shader_info));
}
