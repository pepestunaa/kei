const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });
    const exe = b.addExecutable(.{ .name = "kei-katalog", .root_module = module });
    b.installArtifact(exe);

    const run = b.addRunArtifact(exe);
    run.addPassthruArgs();
    b.step("run", "Periksa katalog lokal Blue Archive").dependOn(&run.step);

    const trace = b.createModule(.{
        .root_source_file = b.path("src/trace.zig"),
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(b.addExecutable(.{ .name = "kei-jejak", .root_module = trace }));

    const config = b.createModule(.{
        .root_source_file = b.path("src/config.zig"),
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(b.addExecutable(.{ .name = "kei-konfig", .root_module = config }));

    const ccdb = b.createModule(.{
        .root_source_file = b.path("src/ccdb.zig"),
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(b.addExecutable(.{ .name = "kei-ccdb", .root_module = ccdb }));

    const preset = b.createModule(.{
        .root_source_file = b.path("src/preset.zig"),
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(b.addExecutable(.{ .name = "kei-preset", .root_module = preset }));

    const test_step = b.step("test", "Uji semua pemeriksa luring");
    for ([_]*std.Build.Module{ module, trace, config, ccdb, preset }) |root| {
        const tests = b.addTest(.{ .root_module = root });
        test_step.dependOn(&b.addRunArtifact(tests).step);
    }
}
