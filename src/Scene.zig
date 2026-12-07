const Allocator = @import("std").mem.Allocator;
const Error = @import("utils").Error;
const Camera = @import("Camera.zig");
const m = @import("math");
const Context = @import("core/Context.zig");
const CmdBuffer = @import("core/CmdBuffer.zig");
const RenderPass = @import("core/RenderPass.zig");

ptr: *anyopaque,
vtable: *const VTable,

const Self = @This();
pub const VTable = struct {
    update: *const fn (*anyopaque, Context, CmdBuffer, *const Camera, State) Error!void,
    draw: *const fn (*anyopaque, CmdBuffer, RenderPass, State) Error!void,
    drawUi: *const fn (*anyopaque) void,
    deinit: *const fn (*anyopaque, Allocator, Context) void,
};

pub const State = struct {
    dt: f32 = 0,
    wireframe: bool = false,
    // arcball: Arcball,
};

pub fn update(self: *Self, ctx: Context, cmd: CmdBuffer, cam: *const Camera, state: State) Error!void {
    try self.vtable.update(self.ptr, ctx, cmd, cam, state);
}

pub fn draw(self: *Self, cmd: CmdBuffer, render_pass: RenderPass, config: State) Error!void {
    try self.vtable.draw(self.ptr, cmd, render_pass, config);
}

pub fn drawUi(self: *Self) void {
    self.vtable.drawUi(self.ptr);
}

pub fn deinit(self: *Self, alloc: Allocator, ctx: Context) void {
    self.vtable.deinit(self.ptr, alloc, ctx);
}
