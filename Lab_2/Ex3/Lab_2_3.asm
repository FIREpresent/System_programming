format ELF64

public _start
public exit
public print_symbl
public print_transfer

section '.data' writable
  n db 105
  m db 7
  k db 15
  symb db ':'
  tran db 0xA
  
section '.text' executable
 _start:
    movzx rax, byte [n]          ; rax = n
    shl rax, 3                   ; rax = n * 8
    inc rax                      ; rax = 8*n + 1

    cvtsi2sd xmm0, rax
    sqrtsd xmm0, xmm0
    cvttsd2si rax, xmm0

    dec rax
    shr rax, 1                   ; rax = n / 2

    mov rdx, rax
    mov rbx, 0
    mov rcx, 0

    mov rcx, 0
    mov rbx, 0

    .iter1:
      inc rbx
      .iter2:

        push rax
        push rdx
        push rcx
        push rbx
        call print_symbl
        pop rbx
        pop rcx
        pop rdx
        pop rax
        inc rcx
        cmp rcx, rbx
        jne .iter2

      xor rcx, rcx
      push rax
      push rdx
      push rcx
      push rbx
      call print_transfer
      pop rbx
      pop rcx
      pop rdx
      pop rax
      cmp rbx, rax
      jne .iter1

    xor rax, rax
    xor rcx, rcx
    xor rbx, rbx
    xor rdx, rdx
    
    call print_transfer
    call exit



print_symbl:
  mov rax, 4
  mov rbx, 1
  mov rcx, symb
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
