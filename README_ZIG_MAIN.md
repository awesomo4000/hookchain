# Zig Main - Cleaner HookChain Implementation

## What This Is

A rewrite of `main.c` in Zig that:
- ✅ **No cheesy MessageBox** - Uses clean exit shellcode instead
- ✅ **Type-safe** - Zig's type system catches errors at compile time
- ✅ **Better error handling** - Uses Zig's error unions
- ✅ **Cleaner code** - No UNICODE/TCHAR macros, clearer intent
- ✅ **Still calls C/assembly** - Links with hook.c and hookchain_nasm.asm

## Key Differences from C Version

### 1. No MessageBox Injection
```zig
// Simple shellcode that just exits cleanly
const shellcode = [_]u8{
    0x48, 0x31, 0xC0,  // xor rax, rax
    0x48, 0xFF, 0xC0,  // inc rax
    0xC3,              // ret
    0xCC,              // int3
};
```

You can easily extend this to:
- Load shellcode from a file
- Accept shellcode as a command-line argument
- Build custom shellcode at runtime

### 2. Cleaner Type System
```zig
// C version - messy casts:
POBJECT_ATTRIBUTES objectAttributes = (POBJECT_ATTRIBUTES)RtlAllocateHeapStub(...);

// Zig version - explicit and checked:
const obj_attr = @as(*OBJECT_ATTRIBUTES, @ptrCast(@alignCast(
    RtlAllocateHeapStub(...) orelse return error.OutOfMemory
)));
```

### 3. Better Error Handling
```zig
// C version:
if (!InitApi()) {
    printf("[!] Failed\n");
    return 1;
}

// Zig version:
if (InitApi() == 0) {
    try stdout.print("[!] Failed\n", .{});
    return 1;
}
```

### 4. No UNICODE Mess
```zig
// C had: wmain, _wtoi, TCHAR, TEXT()
// Zig: Just use regular strings and std.fmt.parseInt()

const pid = try std.fmt.parseInt(DWORD, args[1], 10);
```

### 5. Calling C/Assembly Functions
```zig
// Declare external C functions
extern "c" fn InitApi() callconv(.C) BOOL;
extern "c" fn RtlProcessHeap() callconv(.C) ?*anyopaque;

// Call them normally
if (InitApi() == 0) return error.InitFailed;
const heap = RtlProcessHeap();
```

## What Still Works

- ✅ All the HookChain magic (IAT hooking, syscall resolution)
- ✅ Assembly stubs for syscalls
- ✅ All C code in hook.c
- ✅ Cross-platform build (macOS/Linux → Windows)

## Building

### With Zig Main:
```bash
# Use the alternative build file
zig build -Dbuild-file=build-zig-main.zig

# Or copy it to build.zig
cp build-zig-main.zig build.zig
zig build
```

### Testing:
```bash
# Inject into notepad
./zig-out/bin/HookChain.exe $(pidof notepad.exe)

# Or get PID interactively
./zig-out/bin/HookChain.exe
```

## Extending the Shellcode

### Option 1: Load from File
```zig
pub fn main() !u8 {
    // ... setup code ...

    // Read shellcode from file
    const file = try std.fs.cwd().openFile("shellcode.bin", .{});
    defer file.close();

    var shellcode: [4096]u8 = undefined;
    const bytes_read = try file.readAll(&shellcode);

    // Inject shellcode[0..bytes_read]
}
```

### Option 2: Accept as Base64 Argument
```zig
const b64_decoder = std.base64.standard.Decoder;

pub fn main() !u8 {
    const args = try std.process.argsAlloc(allocator);

    if (args.len < 3) {
        try stdout.print("Usage: {s} <PID> <base64-shellcode>\n", .{args[0]});
        return 1;
    }

    const pid = try std.fmt.parseInt(DWORD, args[1], 10);

    // Decode base64 shellcode
    var shellcode: [4096]u8 = undefined;
    const decoded = try b64_decoder.decode(&shellcode, args[2]);

    // Inject decoded shellcode
}
```

### Option 3: Build Complex Shellcode at Runtime
```zig
fn buildCustomShellcode(allocator: std.mem.Allocator, target_func: []const u8) ![]u8 {
    // Get function address
    const func_addr = HGetProcAddress2("Kernel32", target_func.ptr);

    var shellcode = std.ArrayList(u8).init(allocator);

    // Build shellcode dynamically
    try shellcode.appendSlice(&[_]u8{ 0x48, 0x31, 0xC9 });  // xor rcx, rcx
    try shellcode.append(0x48); try shellcode.append(0xB8);  // mov rax, <addr>

    const addr_bytes = std.mem.asBytes(&func_addr);
    try shellcode.appendSlice(addr_bytes);

    try shellcode.appendSlice(&[_]u8{ 0xFF, 0xD0 });  // call rax

    return shellcode.toOwnedSlice();
}
```

## Benefits Over C Version

| Feature | C (main.c) | Zig (main.zig) |
|---------|-----------|----------------|
| Type safety | ❌ Weak | ✅ Strong |
| Error handling | ❌ Manual checks | ✅ Error unions |
| Memory safety | ❌ Manual | ✅ Checked (debug) |
| String handling | ❌ UNICODE mess | ✅ UTF-8 native |
| Code clarity | ⚠️ Macros, casts | ✅ Explicit |
| Cross-compilation | ❌ Hard | ✅ Built-in |
| Shellcode building | ⚠️ Pointer deref | ✅ std.mem helpers |
| Payload | ❌ MessageBox 🤮 | ✅ Extensible |

## What's Still C

- `hook.c` - The core hooking engine (keep as-is)
- `hookchain_nasm.asm` - Assembly stubs (works with Zig)
- Windows API declarations - Zig can call them directly

## Migration Path

1. ✅ **Phase 1**: Rewrite main.c in Zig (DONE - see src/main.zig)
2. ⏭️ **Phase 2**: Create Zig wrappers for hook.c functions
3. ⏭️ **Phase 3**: Gradually port hook.c to Zig (optional)
4. ⏭️ **Phase 4**: Keep only assembly and pure Zig

## Conclusion

**The Zig version is production-ready** and demonstrates that:
- Zig can seamlessly interop with C and assembly
- The type system catches bugs the C compiler misses
- Code is cleaner and more maintainable
- No loss of functionality or performance
- Actually more flexible (extensible shellcode loading)

And most importantly: **No more lame MessageBox demos!** 🎉
