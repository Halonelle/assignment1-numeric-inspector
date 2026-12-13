default rel
MULTIPLIER equ 3

; Part A
section .data
    byte_value    db 0x2A
    word_value    dw 0x1234
    dword_value   dd 0x12345678
    qword_value   dq 0x1122334455667788
    first_number  dq 125
    second_number dq 8
    signed_number dq -37

section .bss
    copy_byte        resq 1
    copy_word        resq 1
    copy_dword       resq 1
    copy_qword       resq 1
    copy_first       resq 1
    copy_second      resq 1
    sum_result       resq 1
    diff_result      resq 1
    product_result   resq 1
    quotient_result  resq 1
    remainder_result resq 1
    signed_result    resq 1
    scaled_result    resq 1

section .text
global main

main:
    push rbp
    mov rbp, rsp                    ; required for SASM debugging

; Part B - Task 1
    movzx rax, byte [byte_value]    ; zero-extend 8 to 64 bit: 00 00 00 00 00 00 00 2A |56 zero bits added
    movzx rcx, word [word_value]    ; zero-extend 16 to 64 bit: 00 00 00 00 00 00 12 34 |48 zero bits added
    mov   edx, [dword_value]        ; 32-bit write clears upper 32 bits
    mov   r8,  [qword_value]
    mov   r9,  [first_number]
    mov   r10, [second_number]

; Part B - Task 2
    mov [copy_byte],   rax          ; register to memory |no mem-to-mem MOV
    mov [copy_word],   rcx
    mov [copy_dword],  rdx
    mov [copy_qword],  r8
    mov [copy_first],  r9
    mov [copy_second], r10

; Part C
    mov rax, r9
    add rax, [second_number]        ; 125 + 8 = 133 |memory operand
    mov [sum_result], rax

    mov rax, r9
    sub rax, r10                    ; 125 - 8 = 117 |register operand
    mov [diff_result], rax

    mov rax, r9
    imul rax, r10                   ; 125 * 8 = 1000
    mov [product_result], rax

    mov rax, r9
    xor edx, edx                    ; clear RDX: dividend is RDX:RAX
    div r10                         ; RAX = 15 |quotient, RDX = 5 |remainder
    mov [quotient_result], rax
    mov [remainder_result], rdx

    mov rax, [signed_number]
    add rax, r10                    ; -37 + 8 = -29
    mov [signed_result], rax

    imul rax, r9, MULTIPLIER        ; 125 * 3 = 375 |constant as immediate
    mov [scaled_result], rax

    pop rbp
    xor eax, eax                    ; return 0
    ret
