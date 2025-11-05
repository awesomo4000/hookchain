# Build Status - Zig Cross-Compilation

## Current Status: ⚠️ Partial Support

### What Works ✅

- **NASM Assembly**: Successfully converted from MASM to NASM format
- **Cross-platform NASM**: Can assemble `hookchain_nasm.asm` on macOS/Linux/Windows
- **Build System**: `build.zig` structure is correct for Zig 0.15.2

### What Doesn't Work ❌

- **C Code Compilation**: The C code has deep MSVC dependencies that are difficult to port:
  - Uses MSVC-specific intrinsics and headers
  - Relies on MSVC struct layouts and calling conventions
  - Has MSVC-specific pragma and extension usage
  - Windows header compatibility issues with Clang

## Recommended Approach

### For Windows Users

**Use the Original Visual Studio Build** (easiest):
```bash
msbuild HookChain/HookChain_msg.sln /p:Configuration=Release /p:Platform=x64
```

### For macOS/Linux Users

**Option 1: Use MinGW Cross-Compiler** (recommended for cross-compilation):
```bash
# Install MinGW-w64
brew install mingw-w64  # macOS
# sudo apt install mingw-w64  # Linux

# Compile assembly with NASM
nasm -f win64 HookChain/HookChain/hookchain_nasm.asm -o hookchain.obj

# Compile with MinGW
x86_64-w64-mingw32-gcc \
    -o HookChain.exe \
    HookChain/HookChain/main.c \
    HookChain/HookChain/hook.c \
    hookchain.obj \
    -I HookChain/HookChain \
    -lkernel32 -lntdll \
    -DNDEBUG -D_CONSOLE \
    -std=c11
```

**Option 2: Windows VM/Docker** Build on actual Windows

**Option 3: Use Pre-compiled Binaries** (if available)

## Why Zig Cross-Compilation is Difficult

1. **MSVC-Specific Code**: The code uses `__readgsqword`, `#pragma once` in .c files, and other MSVC extensions
2. **Intrinsics Issues**: Windows.h includes SIMD intrinsics that have compatibility issues
3. **Struct Layout**: Relies on MSVC struct packing and alignment
4. **Calling Conventions**: Assembly stubs expect MSVC x64 calling convention

## Future Work

To enable full Zig cross-compilation, the code would need:

1. **Refactoring**: Remove MSVC-specific code
2. **Compatibility Layer**: Add abstraction for platform-specific intrinsics
3. **Header Cleanup**: Fix `#pragma once` in .c files (should only be in headers)
4. **Type Fixes**: Fix pointer/integer conversions for strict compilers

## Working Alternative: NASM Assembly

The NASM assembly conversion is complete and working:

```bash
# This works on any platform!
nasm -f win64 HookChain/HookChain/hookchain_nasm.asm -o hookchain.obj
```

The object file can then be linked with C code compiled on Windows.

## Conclusion

**For now, this project is best built on Windows** using Visual Studio or MinGW.

The Zig build system is set up and ready, but the C code portability issues prevent full cross-compilation from macOS/Linux.
