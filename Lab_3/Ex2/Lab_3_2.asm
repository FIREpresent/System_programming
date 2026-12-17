format ELF64

public _start
public exit

section '.data' writable
  char_buf db ?
  tran db 0xA

section '.text' executable
 _start:
    mov rcx, [rsp]
    cmp rcx, 4
    jl .no_args

    .body:
        mov rsi, [rsp + 16]
        call convert_loop
        mov r9, rax           ; r9 = число A

        mov rsi, [rsp + 24]
        call convert_loop
        mov r10, rax          ; r10 = число B

        mov rsi, [rsp + 32]
        call convert_loop     ; rax = число C

        ; Считаем формулу: (((A - B) + C) * B)
        sub r9, r10           ; r9 = A - B
        add r9, rax           ; r9 = (A - B) + C
        imul r9, r10          

        mov rax, r9
        mov rbx, 10
        xor r12, r12          ; r12 будет счетчиком цифр (он перенесет syscall)

    .iter:
        xor rdx, rdx
        div rbx     
        
        add rdx, '0'
        push rdx              ; Кладем ASCII-символ цифры прямо в стек
        inc r12

        cmp rax, 0
        jne .iter

    .print_result:
        cmp r12, 0
        je .print_newline

        pop rdx
        mov [char_buf], dl

        mov rax, 1
        mov rdi, 1
        mov rsi, char_buf
        mov rdx, 1 
        syscall

        dec r12
        jmp .print_result

    .print_newline:
        mov rax, 1
        mov rdi, 1
        mov rsi, tran
        mov rdx, 1
        syscall

    .no_args:
        call exit

convert_loop:
    xor rax, rax
    mov r8, 10 

.loop_body:
    xor rbx, rbx
    mov bl, byte [rsi]
    test bl, bl 
    jz .loop_done
    
    sub bl, '0'
    imul rax, r8
    add rax, rbx
    
    inc rsi
    jmp .loop_body

.loop_done:
    ret
    
exit:
  mov rax, 60
  mov rdi, 0
  syscall
  ret
