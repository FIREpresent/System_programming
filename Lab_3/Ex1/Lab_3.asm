format ELF
public _start

section '.data' writeable
    msg1 db "Shagina", 0xA, 0
    msg2 db "Dariya", 0 
    msg3 db "Alekseevna", 0xA, 0
    
    space db " "        
    newline db 0xA      

section '.text' executable
_start:

    mov eax, 4
    mov ebx, 1
    mov ecx, msg1
    mov edx, 8          
    int 0x80

    mov esi, msg2   
    xor edi, edi       

.iter:
    mov al, [esi]
    cmp al, 0
    je .end_msg2

    cmp edi, 0
    je .print_char      

    xor ebx, ebx
.iter2:
    call print_space
    inc ebx
    cmp ebx, edi
    jl .iter2 

.print_char:
    call print_symbl
    call print_transfer
    
    inc esi
    inc edi
    jmp .iter 

.end_msg2:
    mov eax, 4
    mov ebx, 1
    mov ecx, msg3
    mov edx, 11        
    int 0x80

    call exit

print_symbl:
    push eax
    push ebx
    push ecx
    push edx
    
    mov eax, 4
    mov ebx, 1
    mov ecx, esi
    mov edx, 1
    int 0x80
    
    pop edx
    pop ecx
    pop ebx
    pop eax
    ret

print_space:
    push eax
    push ebx
    push ecx
    push edx

    mov eax, 4 
    mov ebx, 1 
    mov ecx, space
    mov edx, 1  
    int 0x80

    pop edx
    pop ecx
    pop ebx
    pop eax
    ret
  
print_transfer:
    push eax
    push ebx
    push ecx
    push edx

    mov eax, 4 
    mov ebx, 1 
    mov ecx, newline    
    mov edx, 1  
    int 0x80

    pop edx
    pop ecx
    pop ebx
    pop eax
    ret
  
exit:
    mov eax, 1
    mov ebx, 0
    int 0x80