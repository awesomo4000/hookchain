# Building HookChain with Zig 0.15.2

This document describes how to build HookChain using the Zig build system with cross-platform support. You can build Windows binaries from **macOS**, **Linux**, or **Windows**.

## Prerequisites

- **Zig 0.15.2** (already installed ✓)
- **NASM assembler** (cross-platform assembler)

## Installing NASM

Choose your platform:

```bash
# macOS
brew install nasm

# Linux (Ubuntu/Debian)
sudo apt install nasm

# Linux (Fedora/RHEL)
sudo dnf install nasm

# Windows (Chocolatey)
choco install nasm

# Windows (Scoop)
scoop install nasm
```

## Build Steps

The build process is now **fully automated** - NASM is invoked automatically by Zig:

```bash
# Build (NASM runs automatically)
zig build

# Build with optimization
zig build -Doptimize=ReleaseFast

# Build from any platform targeting Windows
zig build -Dtarget=x86_64-windows
```

That's it! The build system will:
1. Automatically assemble `hookchain_nasm.asm` with NASM
2. Compile the C source files
3. Link everything into the final Windows executable

### 3. Build the Hook Finder Tool

```bash
# The hook finder is built automatically with the main build
# To run it:
./zig-out/bin/hookchain_finder64.exe
```

## Build Outputs

- `zig-out/bin/HookChain.exe` - Main injection tool
- `zig-out/bin/hookchain_finder64.exe` - Hook detection utility

## Cross-Platform Build Examples

### Build on macOS targeting Windows

```bash
# From macOS, build Windows executables
zig build -Dtarget=x86_64-windows-gnu
```

### Build on Linux targeting Windows

```bash
# From Linux, build Windows executables
zig build -Dtarget=x86_64-windows-gnu
```

### Build on Windows

```bash
# Native Windows build
zig build
```

The output Windows executables will be in `zig-out/bin/` regardless of build platform.

## Differences from Visual Studio Build

### Assembly Syntax

The NASM version (`hookchain_nasm.asm`) has been converted from MASM syntax:

1. **Data declarations**: `QWORD 0h` → `dq 0`
2. **Relative addressing**: Added `[rel variable]` for position-independent code
3. **Labels**: `.label` syntax for local labels
4. **Macros**: Used NASM `%macro` and `%rep` to generate 512 stub functions
5. **Extern/Global**: `EXTERN` → `extern`, `PROC/ENDP` → function labels with `global`

### C Compilation

Zig's C compiler (clang-based) is used instead of MSVC:

- Clang-compatible syntax and warnings
- Same x64 Windows ABI/calling convention
- Cross-compilation support built-in

## Troubleshooting

### "hookchain.obj not found"

Make sure you've assembled the .asm file first (step 1).

### NASM assembly errors

If using the NASM version, ensure you're using NASM 2.15+ which has better Windows x64 support.

### Linking errors with Windows libraries

Zig should automatically link against Windows SDK. If you get undefined references, ensure you're building for Windows target:

```bash
zig build -Dtarget=x86_64-windows-msvc
```

### Macro expansion issues in NASM

The `%rep` and `%assign` macros generate all 512 stub functions. If this fails, you may need to increase NASM's macro expansion limits or split the file.

## Advanced: Pure Zig Build (Future)

Currently, the assembly must be pre-assembled. Future improvements could:

1. Add assembly compilation to build.zig using `b.addSystemCommand()`
2. Port critical assembly functions to Zig inline assembly
3. Use Zig's `@extern` and calling convention features

## Clean Build

```bash
# Remove build artifacts
rm -rf zig-cache zig-out hookchain.obj
```
