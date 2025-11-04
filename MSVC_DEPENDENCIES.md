# Exact MSVC Dependencies in HookChain C Code

This document lists every MSVC-specific dependency that prevents cross-compilation with Clang/GCC.

## 1. Compiler Intrinsics

### Location: `hook.h:104-106`

```c
#if _WIN64
#define NtCurrentTeb()            ((PTEB)__readgsqword(0x30))
#else
#define NtCurrentTeb()            ((PTEB)__readfsdword(0x16))
#endif
```

**Issue**: `__readgsqword` and `__readfsdword` are MSVC intrinsics for reading segment registers.

**Fix**: Replace with inline assembly or compiler-specific equivalents:
```c
#ifdef _MSC_VER
    #define NtCurrentTeb() ((PTEB)__readgsqword(0x30))
#elif defined(__GNUC__) || defined(__clang__)
    static inline PTEB NtCurrentTeb(void) {
        PTEB teb;
        __asm__ volatile ("mov %%gs:0x30, %0" : "=r" (teb));
        return teb;
    }
#endif
```

## 2. Removed #pragma once from .c Files

### Location: `main.c:1` and `hook.c:1` (ALREADY FIXED)

```c
#pragma once  // ❌ Should only be in header files
```

**Issue**: `#pragma once` is for header files, not source files. GCC/Clang error on this.

**Status**: ✅ **Already removed** in our edits.

## 3. Missing Return Types on extern Functions

### Location: `hook.c:22-30`

```c
extern NtAllocateVirtualMemoryStub();          // ❌ No return type
extern NtOpenProcessStub();                    // ❌ No return type
extern NtProtectVirtualMemoryStub();           // ❌ No return type
extern NtReadVirtualMemoryStub();              // ❌ No return type
extern NtWriteVirtualMemoryStub();             // ❌ No return type
extern NtQueryVirtualMemoryStub();             // ❌ No return type
extern RtlCompareStringStub();                 // ❌ No return type
extern RtlEqualStringStub();                   // ❌ No return type
```

**Issue**: MSVC allows implicit `int` return type (old C89 behavior). Modern C (C99+) and GCC/Clang require explicit return types.

**Fix**: Add return types:
```c
extern NTSTATUS NtAllocateVirtualMemoryStub(HANDLE, PVOID*, ULONG_PTR, PSIZE_T, ULONG, ULONG);
extern NTSTATUS NtOpenProcessStub(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES, PCLIENT_ID);
// ... etc for all stubs
extern int RtlCompareStringStub(void);
extern int RtlEqualStringStub(void);
```

## 4. Unicode/Wide Character Functions

### Location: `main.c:6, 15, 25, 65-66`

```c
INT wmain(int argc, char* argv[])              // ❌ wmain is MSVC-specific
{
    dwPID = _wtoi(argv[1]);                     // ❌ _wtoi is MSVC wide char function
    //...
    TCHAR Text[] = TEXT("...");                 // ❌ TCHAR/TEXT depend on UNICODE define
    TCHAR Caption[] = TEXT("...");
}
```

**Issue**:
- `wmain` is MSVC's wide-character entry point (not standard C)
- `_wtoi` is MSVC-specific wide-char to integer conversion
- `TCHAR`/`TEXT` macros depend on UNICODE being defined, which we can't use with GNU ABI

**Fix**: Use standard `main` and regular char functions:
```c
int main(int argc, char* argv[])
{
    dwPID = atoi(argv[1]);                      // Standard C
    //...
    char Text[] = "Message Box created from HookChain";
    char Caption[] = "Process injected MessageBox";
}
```

## 5. Function Signature Mismatches

### Location: `hook.c:916, 921`

```c
// Declaration in hook.h:91
SIZE_T HVirtualQuery(_In_ PVOID lpAddress, ...);

// Definition in hook.c:916
SIZE_T HVirtualQuery(_In_ PVOID* lpAddress, ...)  // ❌ PVOID* vs PVOID
```

**Issue**: Pointer level mismatch between declaration and definition. MSVC is lenient, GCC/Clang error.

**Fix**: Make signatures match exactly:
```c
SIZE_T HVirtualQuery(_In_ PVOID lpAddress, _Out_ PVOID lpBuffer, _In_ ULONG dwLength)
SIZE_T HVirtualQueryEx(_In_ HANDLE hProcess, _In_ PVOID lpAddress, _Out_ PVOID lpBuffer, _In_ ULONG dwLength)
```

## 6. Assignment in Conditional

### Location: `hook.c:947`

```c
while (c = (INT)((char)*str++))  // ❌ Assignment in condition
```

**Issue**: GCC/Clang warn about assignment in conditional (common bug pattern). MSVC is lenient.

**Fix**: Add explicit parentheses or use comparison:
```c
while ((c = (INT)((char)*str++)))  // Explicit parentheses to silence warning
```

## 7. NULL Pointer to Integer Conversion

### Location: `hook.c:972`

```c
BOOL GetBaseAddresses(VOID) {
    // ...
    return NULL;  // ❌ Returning NULL from function that returns BOOL (int)
}
```

**Issue**: NULL (void*) to BOOL (int) conversion. MSVC allows, GCC/Clang error.

**Fix**:
```c
return FALSE;  // Or 0
```

## 8. Multi-character Character Constants

### Location: `hook.c:263, 1113`

```c
if ((*(USHORT*)pcName != 'tN'))  // ❌ 'tN' is multi-char constant
```

**Issue**: Multi-character constants like `'tN'` are implementation-defined. Should use integer literal.

**Fix**:
```c
if ((*(USHORT*)pcName != 0x744E))  // 0x744E = 'Nt' in little-endian
// Or use proper string comparison
if (memcmp(pcName, "Nt", 2) != 0)
```

## 9. Type Conversions (Multiple Locations)

### Examples from compilation errors:

```c
// main.c:50
clientId->UniqueProcess = dwPID;
// ❌ DWORD (unsigned long) to HANDLE (void*)

// main.c:159
CreateRemoteThreadEx(hProcess, NULL, NULL, ...)
// ❌ NULL (void*) to SIZE_T (unsigned long long)
// ❌ NULL (void*) to DWORD (unsigned long)

// hook.c:524, 558
while (tmp2->u1.AddressOfData != NULL)
// ❌ ULONGLONG vs void* comparison

// hook.c:1041
kernelbaseBase = LoadLibraryA("kernelbase");
// ❌ HMODULE to FARPROC (incompatible pointer types)
```

**Issue**: GCC/Clang are stricter about pointer/integer conversions than MSVC.

**Fix**: Add explicit casts where appropriate:
```c
clientId->UniqueProcess = (HANDLE)(ULONG_PTR)dwPID;
CreateRemoteThreadEx(hProcess, NULL, 0, ...)  // Use 0 instead of NULL for integer args
while (tmp2->u1.AddressOfData != 0)
kernelbaseBase = (FARPROC)LoadLibraryA("kernelbase");
```

## 10. Format String Issues

### Location: Various printf statements

```c
printf("[*] Creating Handle onto PID %d\n", dwPID);
// ❌ %d for DWORD (unsigned long)

printf("  |--> Implant %s %s->%s 0x%p SSN 0x%02X\n", ..., ssn);
// ❌ %02X for DWORD (unsigned long)
```

**Issue**: Format specifier mismatch. Should use proper format for DWORD.

**Fix**:
```c
printf("[*] Creating Handle onto PID %lu\n", dwPID);  // %lu for unsigned long
printf("... SSN 0x%02lX\n", ssn);  // %lX for unsigned long
```

## 11. Windows SDK Header Incompatibility

### Location: Indirect - via Windows.h includes

```c
#include <Windows.h>
```

**Issue**: When compiled with `-target x86_64-windows-gnu`, Windows.h includes SIMD intrinsics headers (x86intrin.h, immintrin.h, mmintrin.h) that have bugs with Clang's implementation of vector operations.

**Specific Error**:
```
error: first two arguments to '__builtin_shufflevector' must be vectors
```

**Root Cause**: Incompatibility between Clang's SIMD intrinsics and Windows SDK headers when targeting MinGW ABI.

**Fix Options**:
1. Use `-target x86_64-windows-msvc` (requires MSVC libs)
2. Use actual MinGW-w64 GCC compiler instead of Clang
3. Define preprocessor flags to avoid including intrinsic headers

## Summary Table

| Issue | Count | Severity | Fix Difficulty |
|-------|-------|----------|----------------|
| Compiler intrinsics (`__readgsqword`) | 2 | High | Medium |
| Missing return types | 8 | Medium | Easy |
| Unicode functions (`wmain`, `_wtoi`, `TCHAR`) | 5 | Medium | Easy |
| Function signature mismatches | 2 | Medium | Easy |
| Assignment in conditional | 1 | Low | Trivial |
| NULL/type conversions | 10+ | Medium | Easy |
| Multi-char constants | 2 | Low | Trivial |
| Format string issues | 5+ | Low | Trivial |
| Windows SDK header issues | 1 | High | Hard |

## Estimated Fix Effort

- **Easy fixes** (2-4 hours): Items 2-8 are mostly mechanical fixes
- **Medium difficulty** (4-8 hours): Item 1 requires understanding x64 TEB access
- **Hard** (uncertain): Item 11 may require using actual MinGW instead of Clang

**Total estimate**: 8-16 hours to make code portable for GCC/Clang with MinGW.

## Recommendation

For **immediate cross-compilation**: Use MinGW-w64 GCC instead of Zig/Clang. MinGW has better Windows SDK compatibility.

For **long-term portability**: Fix issues 1-10, then the code will compile with any C11 compiler.
