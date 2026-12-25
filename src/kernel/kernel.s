; Este archivo es el principal del kernel,
; contiene la entrada principal al kernel, el
; loop principal, el manejo de las llamadas
; al sistema, y se incluyen todos los archivos
; relacionados con el kernel

; Funciones que contiene este archivo:
; kstart:
; .main_loop:
; .syscall_dispatcher:

; #######################################

bits 16
org 0

;-----------------
; Setup de kernel
;-----------------
    cli
    mov     ax, 0x1000
    mov     ds, ax
    mov     ax, 0x1000
    mov     es, ax
    mov     ax, 0x2000
    mov     ss, ax
    mov     sp, 0xFFFF
    sti

    jmp kstart

%include "src/kernel/data.s"

;---------------------
; Comienzo del kernel
;---------------------
kstart:
    cli

    call    set_ivt
    call    init_video

    mov     ah, 0x03
    mov     al, 01010000b
    call    set_text_color

    mov     ah, 0x02
    mov     bx, OS_name
    call    print_str

    mov     ah, 0x03
    mov     al, 00000000b
    call    set_text_color

    mov     al, " "
    mov     ah, 0x01
    call    putchar

    mov     ah, 0x03
    mov     al, 11000000b
    call    set_text_color

    mov     ah, 0x02
    mov     bx, msg_etapa_desarrollo
    call    print_str

    mov     ah, 0x03
    mov     al, 00000111b
    call    set_text_color

	;  Asignamos sp al usuario
	mov	ax, 0x3000
	mov	word [user_sp], ax

    sti
    jmp     main_loop

;---------------------------
; Loop principal del kernel
;---------------------------
main_loop:
	; buscamos el archivo init.bin para saber que ejecutar

	; buscamos el programa que esta en el archivo

	; nos preparamos para ejecutar el programa

	; antes de llamar al programa, guardamos la pila
	mov		word [kernel_sp], sp
	call	start_terminal

	; Proteccion de pila por si el programa termina
	;  con ret y no con una syscall
	mov		sp, word [kernel_sp]

	jmp     main_loop


;------------------------------------------
; Aqui se procesan las llamadas al sistema
;------------------------------------------
syscall_dispatcher:

	; guardamos la pila del usuario y usamos la pila del kernel

    push    bx
    push    cx
    push    dx
    push    si
    push    es
    push    ds
    push    di

	; Seteamos SI para obtener el argumento de AH
	;  que le dice al kernel que llamada usar
    mov     si, ax
    and     si, 0xFF00
    shr     si, 7
    call    [syscall_vt + si]

    pop     di
    pop     ds
    pop     es
    pop     si
    pop     dx
    pop     cx
    pop     bx

	; restauramos la pila del usuario y guardamos la pila del kernel

    iret

end_program:
	; restauramos la pila del kernel
	mov		sp, word [kernel_sp]
    jmp     main_loop

;--------------------------------------------
; Inclusion de todos los archivos del kernel
;--------------------------------------------
%include "src/kernel/stdio.s"
%include "src/kernel/video.s"
%include "src/kernel/ivt.s"
%include "src/kernel/drivers/vga_driver.s"
%include "src/kernel/drivers/keyboard_driver.s"
%include "src/kernel/drivers/power.s"
%include "src/kernel/disk.s"
%include "src/kernel/drivers/floppy_disk_driver.s"
%include "src/kernel/file_system/fat12.s"

%include "programs/shell.s"
