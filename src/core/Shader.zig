const std = @import("std");
const Allocator = std.mem.Allocator;
const builtin = @import("builtin");
const c = @import("c");
const utils = @import("utils");
const Device = @import("Device.zig");
const errify = utils.errify;
const Error = utils.Error;

ptr: *c.SDL_GPUShader,

const Self = @This();

pub const FORMAT = switch (builtin.os.tag) {
    .linux => c.SDL_GPU_SHADERFORMAT_SPIRV,
    .macos => c.SDL_GPU_SHADERFORMAT_MSL,
    .windows => c.SDL_GPU_SHADERFORMAT_DXIL,
    else => |os| @compileError("unsupported OS: " ++ os),
};

pub const ENTRY_POINT = if (builtin.os.tag == .macos) "main0" else "main";

const extension = switch (builtin.os.tag) {
    .linux => "spv",
    .macos => "msl",
    .windows => "dxil",
    else => @compileError("OS not supported"),
};

/// Embedded shader bytes (caller does @embedFile, so paths resolve relative to caller)
pub const Source = struct {
    code: []const u8,
    /// JSON metadata emitted by shadercross
    meta: []const u8,
};

pub const Stage = enum {
    vert,
    frag,
    comp,
};

pub fn init(device: Device, alloc: Allocator, src: Source, stage: Stage) Error!Self {
    return .{
        .ptr = try createShader(device.ptr, alloc, src, stage),
    };
}

pub fn deinit(self: *Self, device: Device) void {
    c.SDL_ReleaseGPUShader(device.ptr, self.ptr);
}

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

const sep = std.fs.path.sep_str;

pub fn codePath(comptime dir: []const u8, comptime name: []const u8, comptime stage: Stage) []const u8 {
    return dir ++ sep ++ extension ++ sep ++ name ++ "." ++ @tagName(stage) ++ "." ++ extension;
}

pub fn metaPath(comptime dir: []const u8, comptime name: []const u8, comptime stage: Stage) []const u8 {
    return dir ++ sep ++ "json" ++ sep ++ name ++ "." ++ @tagName(stage) ++ ".json";
}
