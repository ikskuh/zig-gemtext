const std = @import("std");
const Translator = @import("translate_c").Translator;

const example_list = [_][]const u8{
    "gem2html",
    "gem2md",
    "streaming-parser",
};

pub fn build(b: *std.Build) void {
    const gemtext = b.addModule("gemtext", .{
        .root_source_file = b.path("src/gemtext.zig"),
    });

    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const translate_c = b.dependency("translate_c", .{});

    const t: Translator = .init(translate_c, .{
        .c_source_file = b.path("include/gemtext.h"),
        .target = target,
        .optimize = optimize,
    });

    const lib = b.addLibrary(.{
        .name = "zig-gemtext",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/lib.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
            .imports = &.{.{ .name = "gemtext", .module = t.mod }},
        }),
        .linkage = .static,
    });
    lib.root_module.addIncludePath(b.path("include")); // Import the C types via translate-c
    b.installArtifact(lib);

    const main_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/tests.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "gemtext", .module = t.mod }},
        }),
    });

    var lib_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/lib.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
            .imports = &.{.{ .name = "gemtext", .module = t.mod }},
        }),
    });
    //lib_tests.linkLibrary(lib);
    lib_tests.root_module.addIncludePath(b.path("include"));

    const test_step = b.step("test", "Run library tests");
    test_step.dependOn(&b.addRunArtifact(main_tests).step);
    test_step.dependOn(&b.addRunArtifact(lib_tests).step);

    const examples = b.step("examples", "Builds all examples");

    inline for (example_list) |example_name| {
        {
            const example = b.addExecutable(.{
                .name = example_name ++ "-zig",
                .root_module = b.createModule(.{
                    .root_source_file = b.path("examples/" ++ example_name ++ ".zig"),
                    .target = target,
                    .imports = &.{.{ .name = "gemtext", .module = gemtext }},
                }),
            });

            examples.dependOn(&b.addInstallArtifact(example, .{}).step);
        }
        {
            const example = b.addExecutable(.{
                .name = example_name ++ "-c",
                .root_module = b.createModule(.{
                    .target = target,
                    .link_libc = true,
                }),
            });
            example.root_module.addCSourceFile(.{
                .file = b.path("examples/" ++ example_name ++ ".c"),
                .flags = &[_][]const u8{
                    "-std=c11",
                    "-Weverything",
                },
            });

            example.root_module.linkLibrary(lib);
            example.root_module.addIncludePath(b.path("include"));

            examples.dependOn(&b.addInstallArtifact(example, .{}).step);
        }
    }
}
