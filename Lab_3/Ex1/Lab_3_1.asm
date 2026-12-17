format ELF64

public _start
public exit
public print_transfer

section '.data' writable
  char_buf db ?
  tran db 0xA  
  
section '.text' executable
 _start:
    mov rcx, [rsp]
    cmp rcx, 2
    jl .no_args

    mov rsi, [rsp + 16]
    
    xor rax, rax
    mov al, [rsi]

    mov rbx, 10
    xor rcx, rcx 

    .iter:
        xor rdx, rdx
        div rbx
        add dl, '0'
        
        push rdx
        inc rcx

        cmp rax, 0
        jne .iter

        
    .print_symbl:
        pop rdx
        mov [char_buf], dl

        push rcx
        mov rax, 1
        mov rdi, 1
        mov rsi, char_buf
        mov rdx, 1
        syscall
        
        pop rcx
        dec rcx
        cmp rcx, 0
        jne .print_symbl

    .no_args:
        call print_transfer
        call exit

print_transfer:
  mov rax, 1
  mov rdi, 1
  mov rsi, tran 
  mov rdx, 1  
  syscall
  ret
    
exit:
  mov rax, 60
  mov rdi, 0
  syscall
  ret

