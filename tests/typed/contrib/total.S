# Writes the sum of a table, with the C library.
#ifdef __x86_64__
#define EXIT_OK 0

        .section .rodata
format:
        .asciz "sum %d\n"
table:
        .long 1, 2, 3, 4
        .set count, (. - table) / 4

        .text
        .globl main
        .type main, @function
main:
        pushq %rbp
        movq %rsp, %rbp
        leaq table(%rip), %rbx
        xorl %esi, %esi
        # the index
        xorl %ecx, %ecx
.Lnext:
        addl (%rbx,%rcx,4), %esi
        incl %ecx
        cmpl $count, %ecx       # four marks
        jb .Lnext
        leaq format(%rip), %rdi
        xorl %eax, %eax
        call printf@PLT
        movl $EXIT_OK, %eax
        leave
        ret
        .size main, . - main
        .section .note.GNU-stack, "", @progbits
#endif
