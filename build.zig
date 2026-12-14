const std = @import("std");
const builtin = @import("builtin");
const translate_c = @import("translate_c");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const sdl_dep = b.dependency("sdl", .{
        .target = target,
        .optimize = optimize,
        //.preferred_linkage = .static,
        //.strip = null,
        //.sanitize_c = null,
        //.pic = null,
        //.lto = null,
        //.emscripten_pthreads = false,
        //.system_include_path = null,
        //.system_framework_path = null,
        //.library_path = null,
    });
    const sdl_lib = sdl_dep.artifact("SDL3");

    const zlm_dep = b.dependency("zlm", .{
        .target = target,
        .optimize = optimize,
    });

    const dvui_dep = b.dependency("dvui", .{
        .target = target,
        .optimize = optimize,
        .backend = .sdl3gpu,
    });

    const math_mod = b.createModule(.{
        .root_source_file = b.path("src/math.zig"),
        .target = target,
        .optimize = optimize,
    });
    math_mod.addImport("zlm", zlm_dep.module("zlm"));

    const utils_mod = b.createModule(.{
        .root_source_file = b.path("src/utils.zig"),
        .target = target,
        .optimize = optimize,
    });

    const mod = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "math", .module = math_mod },
            .{ .name = "utils", .module = utils_mod },
            .{ .name = "dvui", .module = dvui_dep.module("dvui_sdl3gpu") },
            .{ .name = "sdl3gpu-backend", .module = dvui_dep.module("sdl3gpu") },
        },
    });
    mod.linkLibrary(sdl_lib);

    const translate_c_dep = b.dependency("translate_c", .{});
    const translator: translate_c.Translator = .init(translate_c_dep, .{
        .c_source_file = b.addWriteFiles().add("c.h",
            \\#define SDL_DISABLE_OLD_NAMES
            \\#include <SDL3/SDL.h>
            \\#include <SDL3/SDL_revision.h>
            \\#define SDL_MAIN_HANDLED
            \\#include <SDL3/SDL_main.h>
        ),
        .target = target,
        .optimize = optimize,
    });
    translator.linkLibrary(sdl_lib);
    mod.addImport("c", translator.mod);
    utils_mod.addImport("c", translator.mod);

    buildExamples(b, mod, math_mod, target, optimize);
}

fn buildExamples(
    b: *std.Build,
    magma_mod: *std.Build.Module,
    math_mod: *std.Build.Module,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.Optimize,
) void {
    inline for (&.{ "plane", "terrain", "shapes" }) |name| {
        if (builtin.os.tag == .macos or builtin.os.tag == .linux) {
            _ = b.run(&.{ "sh", "build_shaders.sh", "examples/" ++ name ++ "/shaders" });
        }

        const mod = b.createModule(.{
            .root_source_file = b.path("examples/" ++ name ++ std.fs.path.sep_str ++ name ++ ".zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "magma", .module = magma_mod },
                .{ .name = "math", .module = math_mod },
            },
        });
        const exe = b.addExecutable(.{
            .name = name,
            .root_module = mod,
        });
        b.installArtifact(exe);

        const compile_step = b.step("build-" ++ name, "Compile " ++ name);
        const compile_cmd = b.addInstallArtifact(exe, .{});
        compile_step.dependOn(&compile_cmd.step);

        const run_cmd = b.addRunArtifact(exe);
        run_cmd.step.dependOn(compile_step);
        run_cmd.addPassthruArgs();

        const run_step = b.step(name, "Run " ++ name);
        run_step.dependOn(&run_cmd.step);
    }
}
