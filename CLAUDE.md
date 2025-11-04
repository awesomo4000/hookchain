# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

HookChain is a Windows security research project that demonstrates an EDR evasion technique combining IAT (Import Address Table) hooking, dynamic System Service Number (SSN) resolution, and indirect syscalls. This is a **security research tool** designed for authorized penetration testing, security research, and defensive security purposes only.


## Build System

This project requires Windows-specific compilation due to MSVC dependencies.

### Recommended: Visual Studio (Windows)

- **Solution File**: `HookChain/HookChain_msg.sln`
- **Project File**: `HookChain/HookChain/HookChain.vcxproj`
- **Assembler**: MASM (ml64.exe)
- **Platform**: Windows x64 only

```bash
# Using MSBuild (from Visual Studio Developer Command Prompt)
msbuild HookChain/HookChain_msg.sln /p:Configuration=Release /p:Platform=x64
```

### Alternative: MinGW Cross-Compilation (macOS/Linux)

```bash
# Install NASM and MinGW
brew install nasm mingw-w64  # macOS

# Assemble
nasm -f win64 HookChain/HookChain/hookchain_nasm.asm -o hookchain.obj

# Compile and link
x86_64-w64-mingw32-gcc -o HookChain.exe \
    HookChain/HookChain/main.c \
    HookChain/HookChain/hook.c \
    hookchain.obj \
    -I HookChain/HookChain \
    -lkernel32 -lntdll
```

### Zig Build (Experimental - Not Working)

- **Status**: ⚠️ Blocked by MSVC compatibility issues
- See `BUILD_STATUS.md` for details
- The NASM assembly conversion is complete, but C code has MSVC dependencies

## Architecture

### Core Components

1. **IAT Hooking Engine** (`hook.c`, `hook.h`)
   - Modifies Import Address Tables of loaded modules
   - Redirects Win32 API calls to custom stub functions
   - Bypasses inline hooks placed by EDR solutions in ntdll.dll

2. **Syscall Resolution** (`hook.c:FillSyscallTable`)
   - Dynamically resolves System Service Numbers (SSNs) at runtime
   - Handles hooked and unhooked ntdll.dll versions
   - Uses neighbor-based SSN derivation when direct resolution fails
   - Builds a table of syscall information including addresses, SSNs, and hook status

3. **Assembly Stubs** (`hookchain.asm`)
   - Contains low-level assembly implementations for indirect syscalls
   - Implements stub functions that execute syscalls directly
   - Bypasses userland hooks by making syscalls without going through hooked ntdll functions

4. **Injection Payload** (`main.c`)
   - Demonstrates process injection using the HookChain technique
   - Injects a MessageBox shellcode into a remote process
   - Uses redirected API calls that bypass EDR monitoring

5. **Hook Detection Tool** (`enum/hookchain_finder64.c`)
   - Standalone utility to enumerate and detect IAT hooks
   - Lists all Nt/Zw functions and their hook status
   - Analyzes loaded DLLs for hooked imports

### Key Data Structures

- `SYSCALL_LIST`: Table containing up to 512 syscall entries with SSNs, addresses, and hook status
- `SYSCALL_INFO`: Individual syscall metadata (SSN, address, syscall return address, stub function pointer, hash, hook status)
- `MODULE_LIST`: Cached module base addresses to avoid repeated GetModuleHandle calls

### Hash-Based Function Resolution

The code uses djb2 hashing algorithm to resolve functions by hash rather than name strings:
- Reduces static string analysis footprint
- Function names are obfuscated in arrays and reversed at runtime
- Module names stored as character arrays with special encoding

### Critical Functions

- `InitApi()`: Entry point that initializes the hooking chain
- `FillSyscallTable()`: Populates the syscall table with SSNs and addresses
- `ProcAllByAddr()`: Main IAT hooking routine that patches function pointers
- `GetSSN()`: Extracts System Service Numbers from function prologs
- `HGetProcAddress()`: Custom GetProcAddress that returns stub functions for hooked APIs

## Testing

There are no automated tests in this repository. Testing is performed manually against EDR products.

## Research Context

This is a proof-of-concept implementation from security research presented at:
- DEFCON 32
- BlackHat Toronto
- MindTheSec 2024

White papers available in repository root:
- `HookChain_en_v1.5.pdf` (English)
- `HookChain_pt_v1.5.pdf` (Portuguese)

## Development Notes

- The code targets Windows 10+ (checks `OSMajorVersion == 0x0a`)
- Requires x64 architecture
- Uses direct memory manipulation and undocumented Windows internals
- Debug output controlled by `DEBUG` macro in `hook.h`
- Assembly code (`.asm`) requires MASM64 assembler
