const std = @import("std");

pub fn build(b: *std.Build) void {
    // Target x64 Windows with GNU ABI for cross-compilation
    const target = b.standardTargetOptions(.{
        .default_target = .{
            .cpu_arch = .x86_64,
            .os_tag = .windows,
            .abi = .gnu,
        },
    });

    const optimize = b.standardOptimizeOption(.{});

    // Create root module with Zig main
    const root_module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Create executable with Zig main
    const exe = b.addExecutable(.{
        .name = "HookChain",
        .root_module = root_module,
    });

    // Add real hook.c
    exe.addCSourceFile(.{
        .file = b.path("HookChain/HookChain/hook.c"),
        .flags = &[_][]const u8{
            "-std=c11",
            "-DUNICODE",
            "-D_UNICODE",
        },
    });

    // Compile NASM assembly
    const nasm = b.addSystemCommand(&[_][]const u8{
        "nasm",
        "-f",
        "win64",
    });
    nasm.addFileArg(b.path("HookChain/HookChain/hookchain_nasm.asm"));
    nasm.addArg("-o");
    const obj_file = nasm.addOutputFileArg("hookchain.obj");
    exe.addObjectFile(obj_file);

    // Link Windows libraries
    exe.root_module.linkSystemLibrary("kernel32", .{});
    exe.root_module.linkSystemLibrary("ntdll", .{});
    exe.linkLibC();

    // Set subsystem to console
    exe.subsystem = .Console;

    // Install artifact
    b.installArtifact(exe);

    // Create run step
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const run_step = b.step("run", "Run HookChain with Zig main");
    run_step.dependOn(&run_cmd.step);
}
