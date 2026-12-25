;Este archivo contiene el programa de terminal
; para que el usuario interactue con el sistema

; Comandos:
; clear, poweroff, help, exit, ls

start_terminal:
    ; limpiamos la consola
    ;mov ah, 0x05
    ;int 0x80

    call    clear_command_buffer

    mov     ah, 0x02
    mov     bx, msg_welcome
    int     0x80

    ;color del prompt
    mov     ah, 0x03
    mov     al, 00000111b
    int     0x80

    mov     ah, 0x02
    mov     bx, terminal_endl
    int     0x80

    mov     ah, 0x02
    mov     bx, prompt
    int     0x80

    ; cambiamos el color del texto
    mov     ah, 0x03
    mov     al, 00000111b
    int     0x80

	jmp     terminal_loop

;--------------------------

clear_command_buffer:
    push    ax
    push    bx
    push    cx

    mov     byte [terminal_buffer_offset], 0x00

    pop     cx
    pop     bx
    pop     ax
ret

;----------------------

; ################################
; Main loop del programa
; ################################
terminal_loop:

    ;getchar
    mov     ah, 0x06
    int     0x80

    cmp     al, 0x00
    je      terminal_loop

    ;comprobamosbackspace
    cmp     al, 0x08
    je      .callbackspace

    ;comprobamos el salto de linea
    cmp     al, 0x0A
    je      .callprocess_command

	; Si no es un caracter normal,
	;  volvemos al principio del loop
	cmp		al, 0x20
	jl		terminal_loop

    ;metemos el caracter al buffer
.normal_char:
    call    add_char_to_buffer
    jmp     terminal_loop


.callprocess_command:
    call    process_command
    jmp     terminal_loop

.callbackspace:
    call    backspace

    jmp     terminal_loop


;#################################
; Agregando el caracter al buffer
;#################################
;el char esta en AL
add_char_to_buffer:
    push    bx
    push    es

    mov     bx, ds
    mov     es, bx

    xor     bx, bx
    mov     bl, byte [terminal_buffer_offset]

    ;comprobamos que el buffer este lleno
    cmp     bl, 63d ; 63 por si se llena el buffer,
                    ; de espacio para terminar la cadena

    jge     .buffer_full

    mov     byte [command_buffer + bx], al
    inc     bl
    mov     byte [terminal_buffer_offset], bl

    mov     ah, 0x01
    int     0x80

.buffer_full:

    pop     es
    pop     bx
ret

; ########################
; Procesamos elbackspace
; ########################
backspace:
    push    ax
    push    bx

    xor     bx, bx

    ;comprobamos que haya algo en el buffer
    mov     bl, byte [terminal_buffer_offset]
    cmp     bl, 0x00
    je      .endbackspace

    dec     bl
    mov     byte [terminal_buffer_offset], bl

    ; Actualizamos el buffer
    mov     byte [command_buffer + bx], 0x00

    ;imprimimos el back
    mov     ah, 0x01
    mov     al, 0x08
    int     0x80

    mov     al, " "
    int     0x80

    mov     al, 0x08
    int     0x80

.endbackspace:

    pop     bx
    pop     ax
ret

;input
; #####################################
; Identificacion de los comandos
; #####################################
process_command:
    push    ax
    push    bx
    push    cx
    push    si
    push    di
    push    ds
    push    es

    ; Verificamos que haya algo en el buffer
    xor     bx, bx
    mov     bl, byte [terminal_buffer_offset]

    cmp     bl, 0x00
    je      end_process_command

    ; Si hay algo, lo terminamos con 0x00
    mov     byte [command_buffer + bx], 0x00

    ; Identificamos el comando
    ;strcmp
    mov     si, command_clear_screen
    mov     di, command_buffer
    call    strcmp

    cmp     al, 0
    je      .call_exec_clear

    mov     si, command_poweroff
    call    strcmp
    cmp     al, 0
    je      .call_exec_poweroff

    mov     si, command_help
    call    strcmp
    cmp     al, 0
    je     .call_exec_help

    mov     si, command_ls
    call    strcmp
    cmp     al, 0
    je      .call_exec_ls

    mov     si, command_exit
    call    strcmp
    cmp     al, 0
    je      .call_exec_exit

    jmp     .command_not_found

; salto a las rutinas para cada comando interno
.call_exec_clear:
    call    fclear
    jmp     end_process_command

.call_exec_poweroff:
    call    fpoweroff
    jmp     end_process_command

.call_exec_help:
    call    fhelp
    jmp     end_process_command

.call_exec_ls:
    call    fls
    jmp     end_process_command

.call_exec_exit:
    call    fexit
    jmp     end_process_command

    jmp     end_process_command

    ; ####
    ; En caso de que no exista
    ; el comando
.command_not_found:
    mov     ah, 0x02
    mov     bx, terminal_endl
    int     0x80
    mov     bx, msg_command_not_found
    int     0x80

;---------------------------------------------
; Rutina para terminar de procesar el comando
;---------------------------------------------
end_process_command:

    ; ponemos el puntero del buffer en 0
    mov     al, byte [terminal_buffer_offset]
    xor     al, al
    mov     byte [terminal_buffer_offset], al

    mov     ah, 0x02
    mov     bx, terminal_endl
    int     0x80

    mov     bx, prompt
    int     0x80

    pop     es
    pop     ds
    pop     di
    pop     si
    pop     cx
    pop     bx
    pop     ax
ret

;

; ###########################################
; Ejecucion de comandos internos
; ###########################################

fclear:
    ; Llamada para limpiar la consola
    mov     ah, 0x05
    int     0x80
ret

fpoweroff:
    mov     ah, 0x07
    int     0x80
ret

fhelp:
    mov     ah, 0x02
    mov     bx, msg_help
    int     0x80
ret

fls:
    mov     ah, 0x01
    mov     al, "A"
    int     0x80

ret

fexit:
    mov     ah, 0x02
    mov     bx, msg_bye
    int     0x80

    mov     ah, 0x10
    int     0x80

; ------------------

; ####################################
; Funcion para comparar cadenas de bytes
; ####################################
; Se usan los registros si y di para
; las cadenas a comparar
; Coloca en el registro AL un 0 si las cadenas son iguales
; y u 1 si las cadenas no son iguales
strcmp:
    push    bx
    push    si
    push    di

    ; El final de la cadena sera 0x00

.strcmp_loop:
    mov     bl, byte [es:di]
    mov     bh, byte [ds:si]
    inc     di
    inc     si
    cmp     bh, bl
    jne     .str_not_equal

    cmp     bh, 0

    jne     .strcmp_loop

    mov     al, 0
    jmp     .strcmp_done

.str_not_equal:
    mov     al, 1

.strcmp_done:

    pop     di
    pop     si
    pop     bx
ret

; #####################################
; Datos del programa
; #####################################

terminal_buffer_offset db 0 ;puntero del buffer
command_buffer db 64d dup(0) ;bytes reservados para el buffer
prompt db ">", 0x00
prompt_len equ $ - prompt ;longitud del prompt
terminal_endl db 0x0A, 0x0D, 0x00

msg_welcome db "Terminal Integrada", 0x0A, 0x0D, 0x00

command_poweroff db "poweroff", 0x00
command_clear_screen db "clear", 0x00
command_help db "help", 0x00
command_ls db "ls", 0x00
command_exit db "exit", 0x00

msg_command_not_found db "[ X ] Command not found", 0x00
msg_help db 0x0A, 0x0D, "Terminal integrada", 0x0A, 0x0D
         db "Comandos internos:", 0xa, 0xd
         db "clear - Limpiar la pantalla",0xa, 0xd
         db "help - Muestra esta ayuda", 0xa, 0xd
         db "poweroff - Apaga el sistema",0xa, 0xd,
         db "exit - salir del programa", 0xa, 0xd, 0

msg_bye db 0x0a, 0x0d, "bye", 0xa, 0xd, 0x00
