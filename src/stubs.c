// Stub implementations of C functions for testing Zig compilation
#include <stdint.h>
#include <stdlib.h>

typedef int BOOL;
typedef void* PVOID;
typedef unsigned long DWORD;
typedef uint64_t DWORD64;

// Stub functions - just return dummy values for testing
BOOL InitApi(void) { return 1; }
PVOID HGetProcAddress2(const char* imageName, const char* procName) { return (PVOID)0xDEADBEEF; }
PVOID RtlAllocateHeapStub(PVOID heap, unsigned int flags, size_t size) { return malloc(size); }
PVOID RtlProcessHeap(void) { return NULL; }
void SetDebug(BOOL enabled) {}
int NtOpenProcess(void* a, unsigned int b, void* c, void* d) { return 0; }
int NtAllocateVirtualMemory(void* a, void** b, size_t c, size_t* d, unsigned int e, unsigned int f) { return 0; }
