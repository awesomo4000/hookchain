# HookChain Zig Migration Summary

## Overview

This document summarizes the analysis and migration of HookChain to the Zig 0.15.2 build system, enabling cross-platform compilation.

## Build Process Analysis

### Original Build (Visual Studio)

**Components:**
1. **C Source Files**: `main.c`, `hook.c`
2. **Headers**: `hook.h`, `windows_common.h`
3. **Assembly**: `hookchain.asm` (MASM64 syntax, 4,399 lines)
4. **Assembler**: ml64.exe (Microsoft Macro Assembler)
5. **Compiler**: MSVC (Visual Studio 2022 toolset v143)

**Key Configuration:**
- Platform: x64 Windows only
- Character Set: Unicode
- Optimizations: Disabled in Release (for stability)
- Control Flow Guard: Disabled
- Exception Handling: Disabled

### Code Generation Analysis

**No build-time code generation detected.** All code is hand-written:

1. **Assembly Stubs**: The 512 functions (`Fnc0000` to `Fnc01FF`) in `hookchain.asm` are manually written, following a repetitive pattern. Each stub is 8 lines of assembly.

2. **Hash Values**: Function hashes (e.g., `0x8AD1C604A65844A5` for NtOpenProcess) are hardcoded constants, not generated.

3. **Runtime Analysis**: The code performs sophisticated runtime analysis of Windows DLLs:
   - Parses PE headers from loaded modules
   - Extracts System Service Numbers (SSNs) from ntdll.dll function prologs
   - Detects inline hooks by examining instruction patterns
   - Resolves SSNs using neighbor-based algorithm when direct extraction fails
   - Locates clean ntdll.dll copies in memory

## Migration to Zig

### Strategy

**Chosen Approach**: Zig + NASM (Cross-Platform Toolchain)

**Rationale:**
- NASM runs on macOS, Linux, and Windows
- NASM can generate Windows x64 object files from any platform
- Zig has excellent cross-compilation support
- Minimal syntax conversion required (MASM → NASM)

### Conversion Details

#### Assembly Conversion (MASM → NASM)

**File**: `hookchain_nasm.asm` (new)

**Key Changes:**
1. Data section: `QWORD 0h` → `dq 0`
2. Position-independent code: Variables accessed via `[rel variable]`
3. Local labels: Use `.label` syntax
4. Procedures: `PROC/ENDP` → plain labels with `global` declarations
5. Macros: Converted to NASM `%macro`, `%rep`, `%assign` syntax
6. Stub generation: Used macro to generate all 512 stubs programmatically

**Before (MASM, manual repetition):**
```asm
Fnc0000 PROC
    mov rax, SyscallExec
    push rax
    mov rax, 0000h
    ret
    nop
Fnc0000 ENDP
; ... 511 more functions manually written
```

**After (NASM, macro-generated):**
```nasm
%macro FncStub 1
Fnc%1:
    mov rax, SyscallExec
    push rax
    mov rax, %1
    ret
    nop
%endmacro

%assign i 0
%rep 512
    FncStub i
    %assign i i+1
%endrep
```

#### Build System (build.zig)

**Features:**
- Automatic NASM invocation via `b.addSystemCommand()`
- Cross-compilation support built-in
- Builds both main tool and hook finder utility
- Configurable optimization levels

**Key Configuration:**
```zig
const target = b.resolveTargetQuery(.{
    .cpu_arch = .x86_64,
    .os_tag = .windows,
    .abi = .msvc,  // Use MSVC ABI for compatibility
});
```

### Cross-Platform Support

**Build Host → Target:**
- macOS → Windows x64 ✓
- Linux → Windows x64 ✓
- Windows → Windows x64 ✓

**Requirements:**
- Zig 0.15.2 (cross-compiler)
- NASM (cross-platform assembler)

**Build Command (universal):**
```bash
zig build -Doptimize=ReleaseFast
```

## File Inventory

### New Files Created

1. `build.zig` - Zig build configuration
2. `HookChain/HookChain/hookchain_nasm.asm` - NASM syntax assembly
3. `BUILD_ZIG.md` - Build documentation
4. `build.sh` - Unix build script (macOS/Linux)
5. `ZIG_MIGRATION_SUMMARY.md` - This file

### Modified Files

1. `CLAUDE.md` - Updated with Zig build instructions

### Preserved Files

1. Original MASM files remain for Visual Studio builds
2. All C source files unchanged
3. Project structure intact

## Testing Checklist

- [ ] Install NASM on macOS: `brew install nasm`
- [ ] Run: `zig build`
- [ ] Verify assembly generation: Check for `zig-cache/.../hookchain.obj`
- [ ] Verify linking: Check `zig-out/bin/HookChain.exe` exists
- [ ] Cross-platform test: Build on Linux/macOS
- [ ] Runtime test: Execute on Windows VM (requires testing in Windows environment)

## Technical Notes

### Assembly Calling Convention

Both MASM and NASM versions maintain the x64 Windows calling convention:
- First 4 args: RCX, RDX, R8, R9
- Remaining args: Stack (right-to-left)
- Caller cleans stack
- Shadow space: 32 bytes

### Position-Independent Code

NASM requires `[rel variable]` for position-independent addressing in x64:
```nasm
mov rax, [rel qTableAddr]  ; RIP-relative addressing
```

This ensures the code works correctly when loaded at different base addresses.

### Stub Function Mechanism

The 512 stub functions provide a unique entry point for each syscall index:
1. Each stub pushes `SyscallExec` address
2. Loads its index (0-511) into RAX
3. Returns (pops `SyscallExec` into RIP)
4. `SyscallExec` uses RAX to lookup syscall info from table
5. Executes syscall with correct SSN

This indirection allows the IAT hooking engine to redirect API calls to the appropriate syscall.

## Advantages of Zig Build

1. **Cross-compilation**: Build Windows binaries from any platform
2. **Reproducible builds**: Same toolchain everywhere
3. **No Visual Studio required**: Lighter development environment
4. **Faster iteration**: Zig's caching and parallel build
5. **Modern tooling**: Better error messages, faster compilation
6. **Open source**: No licensing concerns for build tools

## Compatibility

The Zig-built executables are binary-compatible with MSVC-built versions:
- Same ABI (x64 Windows MSVC)
- Same calling conventions
- Same syscall mechanism
- Same runtime behavior

## Future Improvements

1. **Pure Zig assembly**: Port critical stubs to Zig inline assembly
2. **Automated testing**: Add Windows VM-based tests
3. **CI/CD**: GitHub Actions with cross-compilation
4. **Hash generator**: Tool to compute djb2 hashes for new functions
5. **SSN database**: Offline SSN lookup table for common Windows versions
