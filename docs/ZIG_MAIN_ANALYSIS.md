# Can main.c be Rewritten in Zig?

## What main.c Does

1. **Parse PID** from command line or stdin
2. **Call `InitApi()`** to initialize the hook chain (C function)
3. **Allocate heap memory** for Windows structures using `RtlAllocateHeapStub()`
4. **Open process** using `NtOpenProcess()` (custom syscall via assembly)
5. **Allocate memory** in remote process via `NtAllocateVirtualMemory()`
6. **Write strings** to remote process memory
7. **Get function addresses** via `HGetProcAddress2()`
8. **Build shellcode** - byte array with embedded pointers
9. **Write shellcode** to remote process
10. **Create remote thread** to execute shellcode
11. **Call `SetDebug(FALSE)`** (assembly function)

## External Functions Called

### From C Code (hook.c):
- `InitApi()` - Initialize hooking system
- `HGetProcAddress2()` - Custom GetProcAddress replacement
- `NtOpenProcess()` - Wrapper for syscall stub
- `NtAllocateVirtualMemory()` - Wrapper for syscall stub

### From Assembly (hookchain.asm):
- `RtlAllocateHeapStub()` - Heap allocation
- `SetDebug()` - Enable/disable debug output

### From Windows APIs:
- `WriteProcessMemory()` - Write to remote process
- `CreateRemoteThreadEx()` - Create thread in remote process
- `GetLastError()` - Get last error code

### Macros:
- `RtlProcessHeap()` - Expands to `NtCurrentPeb()->ProcessHeap`
- `NtCurrentPeb()` - Expands to `NtCurrentTeb()->ProcessEnvironmentBlock`
- `NtCurrentTeb()` - Expands to `__readgsqword(0x30)` ⚠️

## Can Zig Do This? ✅ YES!

### ✅ Easy in Zig:

1. **Command-line parsing**: `std.process.argsAlloc()` or `std.os.argv`
2. **Calling C functions**: `extern "c" fn` declarations
3. **Calling assembly**: Same as C functions (just extern)
4. **Windows APIs**: `std.os.windows` has most APIs
5. **Pointers & memory**: First-class support, safer than C
6. **Type casting**: `@ptrCast`, `@intCast`, `@bitCast`
7. **Byte arrays**: `[N]u8` with comptime or runtime init
8. **Printf**: `std.debug.print()` or `std.io`

### ⚠️ Moderate Challenge:

**Shellcode building** (lines 107-150):
```c
unsigned char p1[] = {
    0x48, 0xba, *((PBYTE)pText), *((PBYTE)pText + 1), ..., *((PBYTE)pText + 7)
    // Embeds 8 bytes of pointer into shellcode
};
```

**Zig solution:**
```zig
var p1: [150]u8 = undefined;
var idx: usize = 0;

// Header bytes
p1[idx] = 0x55; idx += 1;  // push rbp
p1[idx] = 0x48; idx += 1;  // mov rbp, rsp
// ... etc

// Embed pointer as 8 bytes (little-endian)
const pText_bytes = std.mem.asBytes(&pText);
@memcpy(p1[idx..idx+8], pText_bytes);
idx += 8;
```

Or more elegantly with std.mem.writeInt:
```zig
std.mem.writeInt(u64, p1[idx..][0..8], @intFromPtr(pText), .little);
```

### ⚠️ The ONE Problem: `RtlProcessHeap()`

```c
#define RtlProcessHeap() (NtCurrentPeb()->ProcessHeap)
#define NtCurrentPeb() (NtCurrentTeb()->ProcessEnvironmentBlock)
#define NtCurrentTeb() ((PTEB)__readgsqword(0x30))
```

This uses MSVC intrinsic `__readgsqword(0x30)` to read the TEB from GS segment register.

**Zig solutions:**

**Option 1: Call existing C function** (easiest)
```zig
// Keep the C code for this one function
extern "c" fn RtlProcessHeap() callconv(.C) PVOID;
```

**Option 2: Inline assembly** (portable)
```zig
fn NtCurrentTeb() PTEB {
    return asm volatile ("mov %%gs:0x30, %[result]"
        : [result] "=r" (-> PTEB),
    );
}
```

**Option 3: Use Windows API** (cleanest)
```zig
const kernel32 = std.os.windows.kernel32;
// Use GetProcessHeap() instead of RtlProcessHeap()
```

## Zig Advantages Over C

1. **No undefined behavior** - Checked in debug builds
2. **Better error handling** - `error.OutOfMemory` instead of NULL checks
3. **Comptime** - Can build shellcode at compile time if desired
4. **Safe slicing** - Bounds-checked array access
5. **No implicit casts** - More explicit about what's happening
6. **Better string handling** - No null-terminator bugs
7. **Cross-compilation** - Built-in, no need for separate build systems

## Sample Zig Signatures

```zig
// External C functions from hook.c
extern "c" fn InitApi() callconv(.C) c_int;
extern "c" fn HGetProcAddress2(imageName: [*:0]const u8, procName: [*:0]const u8) callconv(.C) ?*anyopaque;

// External assembly functions
extern "c" fn RtlAllocateHeapStub(heap: ?*anyopaque, flags: u32, size: usize) callconv(.C) ?*anyopaque;
extern "c" fn SetDebug(enabled: c_int) callconv(.C) void;

// Syscall wrappers from hook.c
extern "c" fn NtOpenProcess(
    ProcessHandle: *HANDLE,
    AccessMask: u32,
    ObjectAttributes: *OBJECT_ATTRIBUTES,
    ClientId: *CLIENT_ID,
) callconv(.C) i32;

extern "c" fn NtAllocateVirtualMemory(
    ProcessHandle: HANDLE,
    BaseAddress: **anyopaque,
    ZeroBits: usize,
    RegionSize: *usize,
    AllocationType: u32,
    Protect: u32,
) callconv(.C) i32;
```

## Conclusion

**YES, main.c can be completely rewritten in Zig!**

### What Works Out of the Box:
- ✅ All control flow and logic
- ✅ Calling external C/assembly functions
- ✅ Windows API calls
- ✅ Pointer manipulation
- ✅ Memory operations

### Minor Adjustments Needed:
- ⚠️ Shellcode building uses different syntax (but same capability)
- ⚠️ Need to handle `RtlProcessHeap()` macro (3 easy solutions)
- ⚠️ Windows type definitions (can import or redefine)

### Benefits of Zig Version:
- **Safer** - Bounds checking, no UB
- **Cleaner** - No TCHAR/UNICODE macros needed
- **More explicit** - All casts are visible
- **Better errors** - Zig's error messages are excellent
- **Cross-platform build** - Works on macOS/Linux/Windows

**Recommendation**: Rewrite main.c in Zig, keep hook.c as C (for now), link them together!
