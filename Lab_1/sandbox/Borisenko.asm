format ELF
public _start

section '.data' writeable
    msg db "Borisenko"
    len = $ - msg
    newline db 0xA 

section '.text' executable
_start:
    mov ecx, msg
    mov edi, msg + len

.iter:

    cmp ecx, edi
    je .loop_end

    push ecx             

    mov eax, 4
    mov ebx, 1
    mov edx, 1
    int 0x80

    call print_ln

    pop ecx
    inc ecx
    jmp .iter

.loop_end:
    call exit

print_ln:
    mov eax, 4
    mov ebx, 1
    mov ecx, newline
    mov edx, 1
    int 0x80
    ret

exit:
    mov eax, 1
    mov ebx, 0
    int 0x80
