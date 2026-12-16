const std = @import("std");

pub fn build(b: *std.Build) void {
    const module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = b.standardTargetOptions(.{}),
        .optimize = b.standardOptimizeOption(.{}),
    });
    const exe = b.addExecutable(.{ .name = "kei-katalog", .root_module = module });
    b.installArtifact(exe);

    const run = b.addRunArtifact(exe);
    run.addPassthruArgs();
    b.step("run", "Periksa katalog lokal Blue Archive").dependOn(&run.step);

    const tests = b.addTest(.{ .root_module = module });
    b.step("test", "Uji pembaca dan pemeriksa katalog").dependOn(&b.addRunArtifact(tests).step);
}
