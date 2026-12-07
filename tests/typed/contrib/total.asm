;; Writes the sum of a table, with the C library.
%define EXIT_OK 0

%macro print 2
        lea     rdi, [rel %1]
        mov     esi, %2
        xor     eax, eax
        call    printf wrt ..plt
%endmacro

global main
extern printf

section .rodata
format: db "sum %d", 10, 0
table:  dd 1, 2, 3, 4
count:  equ ($ - table) / 4

section .text
main:
        push    rbp
        mov     rbp, rsp
        lea     rbx, [rel table]
        xor     eax, eax
        xor     ecx, ecx
.next:
        add     eax, [rbx + rcx * 4]
        inc     ecx
        cmp     ecx, count      ; four marks
        jb      .next
        print   format, eax
        mov     eax, EXIT_OK
        leave
        ret

section .note.GNU-stack noalloc noexec nowrite progbits
