; HookChain Assembly - NASM syntax (converted from MASM)
; Build: nasm -f win64 hookchain_nasm.asm -o hookchain.obj

section .data
    qTableAddr dq 0
    qListEntrySize dq 0x30
    qStubEntrySize dq 0x14
    qUnhookAddr dq 0
    qUnhookAddr2 dq 0
    qPayloadAddr dq 0
    qPayloadSize dq 0
    qDebug dq 0

    qIdx0 dq 0
    qIdx1 dq 0
    qIdx2 dq 0
    qIdx3 dq 0
    qIdx4 dq 0
    qIdx5 dq 0
    qIdx6 dq 0

extern PrintCall

section .text
global Stop
global GetZeroAddr
global RetZero
global SetDebug
global SetAddr
global ExecAddr
global SetAddr2
global ExecAddr2
global SetPayloadData
global RtlCompareStringStub
global RtlEqualStringStub
global Caller
global Execute
global SetIdx
global SetTableAddr
global SetIdxProc
global SyscallExec
global NtOpenProcessStub
global NtProtectVirtualMemoryStub
global NtReadVirtualMemoryStub
global NtWriteVirtualMemoryStub
global NtAllocateVirtualMemoryStub
global NtDelayExecutionStub
global NtQueryVirtualMemoryStub
global GetData
global GetAddr

; Export all Fnc stub functions
%assign i 0
%rep 512
    global Fnc%[i]
    %assign i i+1
%endrep

Stop:
    int 3
    ret

GetZeroAddr:
    jmp short .st1
.st2:
    pop rax
    ret
.st1:
    call .st2

RetZero:
    xor rax, rax
    ret

SetDebug:
    mov [rel qDebug], rcx
    xor rax, rax
    ret

SetAddr:
    mov [rel qUnhookAddr], rcx
    xor rax, rax
    ret

ExecAddr:
    mov rax, [rel qUnhookAddr]
    test rax, rax
    je .e1
    jmp rax
.e1:
    ret

SetAddr2:
    mov [rel qUnhookAddr2], rcx
    xor rax, rax
    ret

ExecAddr2:
    mov rax, [rel qUnhookAddr2]
    test rax, rax
    je .e1
    jmp rax
.e1:
    ret

SetPayloadData:
    mov [rel qPayloadAddr], rcx
    mov [rel qPayloadSize], rdx
    xor rax, rax
    ret

RtlCompareStringStub:
    xor rax, rax
    ret

RtlEqualStringStub:
    mov rax, 1
    ret

Caller:
    mov rax, [rsp]
    ret

Execute:
    push rbp
    mov rbp, rsp
    mov rax, rcx
    sub rsp, 0x20
    xor rdx, rdx
    dec rdx
    shl rdx, 4
    and rsp, rdx
    xor rdx, rdx
    mov rcx, rdx
    mov r8, rdx
    mov r9, rdx
    mov [rsp], rdx
    mov [rsp + 0x08], rdx
    mov [rsp + 0x10], rdx
    mov [rsp + 0x18], rdx
    call rax
    mov rsp, rbp
    pop rbp
    ret

SetIdx:
    xor rax, rax
    lea r12, [rel qIdx0]
    mov [r12 + rcx * 8], rdx
    mov rax, 1
    ret

SetTableAddr:
    xor rax, rax
    mov qword [rel qTableAddr], 0
    mov [rel qTableAddr], rcx
    call GetAddr
    xor r11, r11
    mov r14, rax
    mov rcx, 0x200
.L1:
    mov rax, r11
    mov rdx, [rel qStubEntrySize]
    mul rdx
    push rcx
    mov rcx, r11
    lea rdx, [r14 + rax]
    call SetIdxProc
    pop rcx
    inc r11
    loop .L1

    mov rax, 1
    ret

SetIdxProc:
    mov rax, rcx
    mov r12, rdx
    mov rdx, [rel qListEntrySize]
    mul rdx
    mov rdx, r12
    mov r12, [rel qTableAddr]
    lea rax, [r12 + rax]
    mov [rax + 0x18], rdx
    ret

SyscallExec:
    cmp qword [rel qDebug], 1
    jne .exec

    ; Debug callback
    push rsi
    mov rsi, [rsp + 0x08]
    push rbp
    push rax
    push rcx
    push rdx
    push r8
    push r9
    mov rbp, rsp
    mov rcx, rax
    mov rdx, rsi
    mov r8, rsp
    sub rsp, 0x20
    call PrintCall
    mov rsp, rbp
    pop r9
    pop r8
    pop rdx
    pop rcx
    pop rax
    pop rbp
    pop rsi

.exec:
    sub rsp, 0x08
    push r12
    push r9
    push r8
    push rdx
    push rcx
    push rbp
    mov rbp, rsp

    mov r12, rdx
    mov rdx, [rel qListEntrySize]
    mul rdx
    mov rdx, r12
    mov r12, [rel qTableAddr]
    lea rax, [r12 + rax]
    mov r12, [rax + 0x10]
    mov rax, [rax]

    mov [rbp + 0x30], r12
    mov rsp, rbp
    pop rbp
    pop rcx
    pop rdx
    pop r8
    pop r9
    pop r12

    mov r10, rcx
    ret

; Critical syscall stubs
NtOpenProcessStub:
    mov rax, [rel qIdx0]
    jmp SyscallExec

NtProtectVirtualMemoryStub:
    mov rax, [rel qIdx1]
    jmp SyscallExec

NtReadVirtualMemoryStub:
    mov rax, [rel qIdx2]
    jmp SyscallExec

NtWriteVirtualMemoryStub:
    mov rax, [rel qIdx3]
    jmp SyscallExec

NtAllocateVirtualMemoryStub:
    mov rax, [rel qIdx4]
    jmp SyscallExec

NtDelayExecutionStub:
    mov rax, [rel qIdx5]
    jmp SyscallExec

NtQueryVirtualMemoryStub:
    mov rax, [rel qIdx6]
    jmp SyscallExec

GetData:
    mov r10, rcx
    mov r11, rdx
    mov rdx, [rel qListEntrySize]
    mul rdx
    mov rdx, r12
    mov r12, [rel qTableAddr]
    lea rax, [r12 + rax]
    lea r12, [rax + 0x10]
    mov [r10], rax
    mov [r11], r12
    mov rax, 1
    ret

GetAddr:
    lea rax, [rel .L1]
    inc rax
    ret
.L1:
    nop

; Generate 512 stub functions (Fnc0000 through Fnc01FF)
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
