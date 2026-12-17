format ELF64

public _start
public exit
public print_symbl
public print_transfer

section '.data' writable
  place db ?
  place2 db "S=yyblCMJzdDhDeSKlWGmMX"
  plen = $ - place2
  tran db 0xA  
  
section '.text' executable
 _start:
    mov rcx, place2 + plen - 1
    mov rbx, place2 - 1

    .iter1:
      push rbx
      push rcx
      call print_symbl
      pop rcx
      pop rbx
      
      dec rcx
      cmp rbx, rcx
    jne .iter1

    xor rcx, rcx
    xor rbx, rbx
    call print_transfer
    call exit
    


print_symbl:
  mov al, [rcx]
  mov [place], al
  
  mov rax, 4
  mov rbx, 1
  mov rcx, place
  mov rdx, 1
  int 0x80
  ret

print_transfer:
  mov rax, 4 
  mov rbx, 1 
  mov rcx, tran 
  mov rdx, 1  
  int 0x80
  ret
    
exit:
  mov rax, 1 
  mov rbx, 0 
  int 0x80
