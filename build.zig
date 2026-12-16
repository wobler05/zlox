const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // root module
    const zlox = b.addModule("zlox", .{
        .root_source_file = b.path("src/zlox.zig"),
        .target = target,
        .optimize = optimize,
    });

    // to execute
    const exe = b.addExecutable(.{
        .name = "z_lox",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .imports = &.{
                .{ .name = "zlox", .module = zlox },
            },
            .target = target,
            .optimize = optimize,
        }),
    });

    b.installArtifact(exe);

    // run step
    const run_app = b.addRunArtifact(exe);
    run_app.step.dependOn(b.getInstallStep());
    run_app.addPassthruArgs();
    const app_step = b.step("run", "Run the program");
    app_step.dependOn(&run_app.step);

    // tests module
    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/tests.zig"),
            .imports = &.{
                .{ .name = "zlox", .module = zlox },
            },
            .target = target,
            .optimize = optimize,
        }),
    });

    // test step
    const run_tests = b.addRunArtifact(tests);
    const test_step = b.step("test", "Run all tests");
    test_step.dependOn(&run_tests.step);
}
