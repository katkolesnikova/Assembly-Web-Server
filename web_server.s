.intel_syntax noprefix 
.globl _start

.section .text

_start:
    mov rax, 41 # socket
    mov rdi, 2 # AF_INET
    mov rsi, 1 # SOCK_STREAM
    mov rdx, 0
    syscall #opens the socket

    

    mov rbx, rax # fd stored in rbx
    mov rax, 49 # bind
    mov rdi, rbx # fd
    mov rsi, OFFSET data_stuff # &ipv4_sockaddr
    mov rdx, 16 # size
    syscall # binds to a port

    
    mov rax, 50
    mov rsi, 0
    syscall #listens on port

start_accept:

    xor rdi, rdi
    #accept
    mov rax, 43 #accept connection
    mov rdi, rbx
    mov rsi, 0 #addr = null
    mov rdx, 0 #adderlen = null
    mov r10, rdi
    syscall
    mov r12, rax #client fd stored in r12

    #fork
    mov rax, 57
    syscall

    cmp rax, 0
    je child #child process handles reading and writing
    jmp parent #parent process closes the connection and continues listening on the port

    parent:
    # close client fd
    mov rax, 3
    mov rdi, r12
    syscall
    jmp start_accept #jumps to the beginning of the listening loop

    child:

    mov rax, 3
    #mov rdi, r12
    #syscall


    #read from client
    mov rax, 0
    mov rdi, r12
    mov rsi, OFFSET buf
    mov rdx, 512
    syscall
    mov r14, rax

    mov al, [rsi]
    cmp al, 0x50
    je POST

    GET: #This section is called if the client wants to read
    #open
    
    xor rsi, rsi
    xor r9, r9
    mov rsi, OFFSET buf
    add rsi, 4
    mov r9, rsi
    GET_PATH1:
    mov al, [r9]
    cmp al, 0x20
    je done
    inc r9
    jmp GET_PATH1 

    done:
    mov byte ptr [r9], 0
    mov rax, 2
    mov rdi, rsi
    mov rsi, 0
    syscall #above reads the file path the client wishes to read from

    #read file contents
    mov rdi, rax
    mov rax, 0
    mov rsi, OFFSET buf2
    mov rdx, 256
    syscall

    #close
    mov r14, rax
    mov rax, 3
    syscall



    #write response
    mov rax, 1
    mov rdi, r12 #moving client_fd into rdi
    mov rsi, OFFSET write
    mov rdx, 19 #size
    syscall

    #write response_2
    mov rax, 1
    mov rsi, OFFSET buf2
    mov rdx, r14
    syscall
    jmp EXIT



    POST: #This section is called if the client wants to write

    
    
    xor rsi, rsi #parses file name
    xor r9, r9
    mov rsi, OFFSET buf
    add rsi, 5
    mov r9, rsi
    GET_PATH2:
    mov al, [r9]
    cmp al, 0x20
    je DONE
    inc r9
    jmp GET_PATH2

    DONE:
    mov byte ptr [r9], 0
    mov rax, 2
    mov rdi, rsi
    mov r8, rsi
    mov rsi, 64|1
    mov rdx, 511
    syscall#opens file for writing

    mov rsi, r8
    xor r9, r9
    mov r9, rax

    GET_DATA: #extracts data from client request
    mov al, [rsi]
    cmp al, 0x0a
    jne NEXT_CHAR
    inc rsi
    inc rsi
    mov al, [rsi]
    cmp al, 0x0a
    jne NEXT_CHAR
    inc rsi
    jmp DONE2

    NEXT_CHAR:
    inc rsi
    jmp GET_DATA

    DONE2:
    push rsi

    xor rdx, rdx
    length: #computes text length
    mov al, [rsi]
    cmp al, 0x00
    je done3
    inc rsi
    add rdx, 1
    jmp length

    done3:

    pop rsi

    #writes into the file
    mov rax, 1
    mov rdi, r9 #r9 = file fd
    #mov rsi, OFFSET buf2
    syscall


    #close
    mov rax, 3
    syscall



    #write response
    mov rax, 1
    mov rdi, r12 #moving client_fd into rdi
    mov rsi, OFFSET write
    mov rdx, 19 #size
    syscall

    EXIT:

    #exit 0
    mov rax, 60
    mov rdi, 0
    syscall


.section .data
data_stuff:
.short 2
.short 0x5000
.space 4, 0
.space 4, 0
.space 4, 0

write:
.asciz "HTTP/1.0 200 OK\r\n\r\n"

buf:
.space 256, 0x00

buf2:
.space 256, 0x00



