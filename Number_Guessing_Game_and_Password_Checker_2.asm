; ==========================================================
;  PROJECT : NUMBER GUESSING GAME & PASSWORD CHECKER
;  SUBJECT : Computer Organization & Assembly Language (COAL)
;  BY      : ANAM RUBAB
;  DEGREE  : BS Computer Science (5th Semester)
;  ASSEMBLER: emu8086 (8086 Assembly, DOS interrupts)
; ==========================================================
;  Features:
;   1. Number Guessing Game  - guess a secret digit (1-9) in 5 tries
;   2. Password Checker      - 3 tries, input hidden with '*'
;   3. Exit
;
;  Concepts used: registers, memory, MOV/ADD/SUB/DIV, CMP,
;  conditional jumps, loops, procedures (CALL/RET), macros,
;  string instructions (CMPSB), INT 21h DOS services.
; ==========================================================

; ---------- MACRO: print a '$' terminated string ----------
show macro msg
    lea dx, msg
    mov ah, 09h
    int 21h
endm

.model small
.stack 100h

.data
    ; ----- common messages -----
    newline_msg db 0Dh,0Ah,'$'

    banner_msg  db 0Dh,0Ah
                db '=======================================',0Dh,0Ah
                db '  NUMBER GUESSING GAME & PASSWORD CHECKER',0Dh,0Ah
                db '             By Anam Rubab',0Dh,0Ah
                db '=======================================',0Dh,0Ah,'$'

    menu_msg    db 0Dh,0Ah
                db '------------- MAIN MENU -------------',0Dh,0Ah
                db ' 1. Play Number Guessing Game',0Dh,0Ah
                db ' 2. Password Checker',0Dh,0Ah
                db ' 3. Exit',0Dh,0Ah
                db 'Enter your choice (1-3): $'

    invalid_msg db 0Dh,0Ah,'Invalid choice! Please enter 1, 2 or 3.',0Dh,0Ah,'$'
    bye_msg     db 0Dh,0Ah,'Thank you for using the program. Goodbye!',0Dh,0Ah,'$'

    ; ----- guessing game messages -----
    game_title  db 0Dh,0Ah,'======= NUMBER GUESSING GAME =======',0Dh,0Ah,'$'
    game_rules  db 'I have picked a secret number between 1 and 9.',0Dh,0Ah
                db 'You have 5 attempts to guess it.',0Dh,0Ah,'$'
    ask_guess   db 0Dh,0Ah,'Enter your guess (1-9): $'
    high_msg    db 0Dh,0Ah,'Too HIGH! Try a smaller number.$'
    low_msg     db 0Dh,0Ah,'Too LOW! Try a bigger number.$'
    left_msg    db 0Dh,0Ah,'Attempts left: $'
    bad_msg     db 0Dh,0Ah,'Invalid input! Enter a digit from 1 to 9.$'
    win_msg     db 0Dh,0Ah,'*** CONGRATULATIONS! You guessed it right! ***',0Dh,0Ah,'$'
    lose_msg    db 0Dh,0Ah,'GAME OVER! You are out of attempts.',0Dh,0Ah
                db 'The secret number was: $'

    ; ----- password checker messages -----
    pass_title  db 0Dh,0Ah,'======= PASSWORD CHECKER =======',0Dh,0Ah
                db 'You have 3 attempts. (Hint: first name + @ + processor model)',0Dh,0Ah,'$'
    ask_pass    db 0Dh,0Ah,'Enter password: $'
    ok_msg      db 0Dh,0Ah,'ACCESS GRANTED! Welcome.',0Dh,0Ah,'$'
    wrong_msg   db 0Dh,0Ah,'ACCESS DENIED! Wrong password.',0Dh,0Ah,'$'
    locked_msg  db 0Dh,0Ah,'Too many wrong attempts. System LOCKED!',0Dh,0Ah,'$'

    ; ----- variables -----
    secret      db ?                ; secret number for the game
    attempts    db ?                ; attempts left in the game

    password    db 'anam@8086'      ; stored password
    pass_len    equ $-password      ; length of stored password (9)
    input_buf   db 20 dup(0)        ; buffer for typed password

.code
main proc
    mov ax, @data                   ; initialize data segment
    mov ds, ax
    mov es, ax                      ; ES = DS (needed for CMPSB)

    show banner_msg

menu:
    show menu_msg
    mov ah, 01h                     ; read one character with echo
    int 21h

    cmp al, '1'
    je  do_game
    cmp al, '2'
    je  do_pass
    cmp al, '3'
    je  do_exit

    show invalid_msg
    jmp menu

do_game:
    call guess_game
    jmp menu

do_pass:
    call pass_check
    jmp menu

do_exit:
    show bye_msg
    mov ah, 4Ch                     ; terminate program
    int 21h
main endp

; ==========================================================
;  PROCEDURE: guess_game
; ==========================================================
guess_game proc
    show game_title
    show game_rules

    ; --- generate a "random" number 1-9 using system clock ---
    mov ah, 2Ch                     ; get time, DL = 1/100 seconds
    int 21h
    mov al, dl
    xor ah, ah                      ; AX = 0..99
    mov bl, 9
    div bl                          ; AH = remainder (0..8)
    inc ah                          ; now 1..9
    mov secret, ah

    mov attempts, 5

guess_loop:
    cmp attempts, 0
    je  game_lost

    show ask_guess
    mov ah, 01h                     ; read digit
    int 21h

    cmp al, '1'                     ; validate input '1'..'9'
    jb  bad_input
    cmp al, '9'
    ja  bad_input

    sub al, 30h                     ; ASCII -> number
    dec attempts

    cmp al, secret
    je  game_won
    jb  too_low

    show high_msg                   ; guess > secret
    jmp show_left

too_low:
    show low_msg                    ; guess < secret

show_left:
    show left_msg
    mov dl, attempts
    add dl, 30h                     ; number -> ASCII
    mov ah, 02h
    int 21h
    show newline_msg
    jmp guess_loop

bad_input:
    show bad_msg
    jmp guess_loop

game_won:
    show win_msg
    ret

game_lost:
    show lose_msg
    mov dl, secret
    add dl, 30h
    mov ah, 02h
    int 21h
    show newline_msg
    ret
guess_game endp

; ==========================================================
;  PROCEDURE: pass_check
; ==========================================================
pass_check proc
    show pass_title
    mov bl, 3                       ; 3 attempts

pass_try:
    cmp bl, 0
    je  pass_locked

    show ask_pass
    lea di, input_buf               ; DI -> buffer
    xor cx, cx                      ; CX = characters typed

read_char:
    mov ah, 08h                     ; read char WITHOUT echo
    int 21h
    cmp al, 0Dh                     ; Enter pressed?
    je  end_read
    cmp al, 08h                     ; Backspace pressed?
    je  do_back
    cmp cx, 20                      ; buffer full?
    jae read_char

    mov [di], al                    ; store character
    inc di
    inc cx
    mov dl, '*'                     ; show * instead of character
    mov ah, 02h
    int 21h
    jmp read_char

do_back:
    cmp cx, 0
    je  read_char
    dec di
    dec cx
    mov ah, 02h
    mov dl, 08h                     ; move cursor back
    int 21h
    mov ah, 02h
    mov dl, ' '                     ; erase the *
    int 21h
    mov ah, 02h
    mov dl, 08h                     ; move cursor back again
    int 21h
    jmp read_char

end_read:
    show newline_msg
    cmp cx, pass_len                ; first compare lengths
    jne wrong

    cld                             ; compare forward
    lea si, password
    lea di, input_buf
    repe cmpsb                      ; compare CX bytes
    jne wrong

    show ok_msg
    ret

wrong:
    dec bl
    show wrong_msg
    jmp pass_try

pass_locked:
    show locked_msg
    ret
pass_check endp

end main
