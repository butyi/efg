; =============================================================================
; Team Leave Gift gadget with 9S08DZ60 board.
; https://github.com/butyi/efg.git
; =============================================================================

; ===================== INCLUDE FILES ==========================================
#include "dz60.inc"
#include "adc.asm"
#include "cop.asm"              ; Watchdog
#include "iic.asm"
#include "ssd1306.asm"          ; 0.96" 128x64 OLED display
#include "logo.inc"
#include "fonttab.inc"
; ====================  EQUATES ===============================================

; ====================  VARIABLES  ============================================

#RAM
random	ds      1       ; random number for length of frozzen animation
loopcnt	ds      1       ; number of good animations before a frozzen animation


; ====================  PROGRAM START  ========================================
#ROM
start:
        sei                     ; disable interrupts

        ldhx    #XRAM_END       ; H:X points to SP
        txs                     ; init Stack Pointer

        lda     #10
        jsr     sleep           ; wait to wake up hw from reset

        jsr     COP_Init        ; watchdog init
        jsr     ADC_Init        ; ADC init for randdom number
        jsr     IIC_Init        ; I2C init for communication with display

        mov	#$21,random     ; first length of frozzen animation
        mov	#1,loopcnt      ; first freze the second animation

        cli

        ; Init debug LED
        mov     #PIN6_,PTA      ; Switch LED On on PTA6
        mov     #PIN6_,DDRA     ; PTA6 output

        ; Print display
        jsr     IIC_wfe         ; Wait for end of action list
        jsr     DISP_init       ; Initialize display

        lda     #10
        jsr     sleep

        ldhx    #logo
        jsr     DISP_image	; Draw splash screen

        jsr     DISP_fadein

        lda     #100
        jsr     sleep           ; Splash screen duration

        jsr     DISP_fadeout

        ldhx    #startscreen    ; Print text info
        clra                    ; Left top corner of display 
        jsr     DISP_print      ; Print string

        jsr     DISP_fadein

        lda     #150
        jsr     sleep           ; Text info duration

        jsr     DISP_fadeout

        ldhx    #truck
        jsr     DISP_image      ; Draw truck

        jsr     DISP_fadein

; ====================  MAIN LOOP  ========================================
main

        ; Show truck (redraw is needed, because asynchron sleep cause shift after a while)
        ldhx    #truck
        jsr     DISP_image

        ; Standing
        lda     #10
        jsr     sleep

        ; Start with slow speed (SPEED_5)
        jsr     DISP_scroll_start

        lda     #4
        jsr     sleep

        ; Speed up
        lda     #SPEED_4
        jsr     DISP_scroll_speed

        lda     #5
        jsr     sleep

        ; Speed up
        lda     #SPEED_3
        jsr     DISP_scroll_speed

        lda     #6
        jsr     sleep

        ; Speed up to fastest speed
        lda     #SPEED_2
        jsr     DISP_scroll_speed

        lda     #81
        jsr     sleep

        ; Slow down
        lda     #SPEED_3
        jsr     DISP_scroll_speed

        lda     #6
        jsr     sleep

        ; Slow down
        lda     #SPEED_4
        jsr     DISP_scroll_speed

        lda     #5
        jsr     sleep

        ; Slow down to slowest speed
        lda     #SPEED_5
        jsr     DISP_scroll_speed

        lda     #4
        jsr     sleep

        ; Stop animation
        jsr     DISP_scroll_stop

        dec	loopcnt         ; Check if still good animation is needed
        bne	main            ; If yes, jump back to restart the good animation

        ; Here comes the execution, if broken animation is needed
        ; Standing
        lda     #10
        jsr     sleep

        ; Start with slow speed (SPEED_5)
        jsr     DISP_scroll_start

        lda     #4
        jsr     sleep

        ; Speed up still like good animation
        lda     #SPEED_4
        jsr     DISP_scroll_speed

        lda     #5
        jsr     sleep

        ; Speed up still like good animation
        lda     #SPEED_3
        jsr     DISP_scroll_speed

        lda     #6
        jsr     sleep

        ; Speed up to fastest speed, still like good animation
        lda     #SPEED_2
        jsr     DISP_scroll_speed

        ; Get random length of frozzen animation
        jsr	GenRnd

        ; Keep moving less time by 'random' to intentionally not reach the correct position
        lda     #81+6+5+4
        sub	random
        jsr     sleep

        ; Frezee it to make Effi crazy
        jsr     DISP_scroll_stop

        ; Keep it stopped while remaining time of theoretical good animation
        lda     #10
        add	random
        jsr     sleep

        ; Calculate number of good animation from 'random'
        lda	random
        and	#$07	; Keep only 3 LSB bits (value will be 0...7)
        add	#3      ; value to be 3...10
        sta	loopcnt

        ; Start with slow speed (SPEED_5)
        lda     #SPEED_5
        jsr     DISP_scroll_speed

        ; Redraw to start from begining of animation
        jmp	main


; ===================== ROUTINES ================================================

; Ramp down the contrast and finally switch off the display
DISP_fadeout
        lda     #$3F
        jsr     DISP_consrast
        lda     #2
        bsr     sleep
        lda     #$1F
        jsr     DISP_consrast
        lda     #2
        bsr     sleep
        lda     #$0F
        jsr     DISP_consrast
        lda     #2
        bsr     sleep
        lda     #$07
        jsr     DISP_consrast
        lda     #1
        bsr     sleep
        lda     #$03
        jsr     DISP_consrast
        lda     #1
        bsr     sleep
        lda     #$01
        jsr     DISP_consrast
        lda     #1
        bsr     sleep
        jsr     DISP_off
        rts

; Switch on the display and ramp up the contrast
DISP_fadein
        jsr     DISP_on
        lda     #1
        bsr     sleep
        lda     #$03
        jsr     DISP_consrast
        lda     #1
        bsr     sleep
        lda     #$07
        jsr     DISP_consrast
        lda     #1
        bsr     sleep
        lda     #$0F
        jsr     DISP_consrast
        lda     #2
        bsr     sleep
        lda     #$1F
        jsr     DISP_consrast
        lda     #2
        bsr     sleep
        lda     #$3F
        jsr     DISP_consrast
        lda     #2
        bsr     sleep
        lda     #$7F
        jsr     DISP_consrast
        rts

; Do nothing for a while. Register A defines the length.
sleep
        psha                    ; save sleep loop counter
        ldhx    #6246         ; value is fine tune to cause that long delay, like scroll
sleep_l        
        jsr     KickCop         ; Update watchdog
        aix     #-1             ; HX--
        cphx    #0              ; compare with 0
        bne     sleep_l         ; If not yet zero, jump back
        pula                    ; restore sleep loop counter
        deca                    ; decrease sleep loop counter
        tsta                    ; Update status flags. This is not needed actually, because 'deca' instruction updates the zero flag which is checked by next condditional branch instruction
        bne     sleep           ; Continue the sleep if sleep loop counter not yet zero
        lda     PTA             ; Toggle debug LED at and of each speel call
        eor     #PIN6_
        sta     PTA
        rts


; Generate random number between 10 and 41
; using ADC conversion of floating and not used pins
GenRnd
        ldx	#PIN5.
        bsr	RndFromAdcCh
        ldx	#PIN4.
        bsr	RndFromAdcCh
        ldx	#PIN3.
        bsr	RndFromAdcCh
        ldx	#PIN2.
        bsr	RndFromAdcCh
        ldx	#PIN1.
        bsr	RndFromAdcCh
        ldx	#PIN0.
        bsr	RndFromAdcCh

        and	#$1F	; limit at 31
        add	#10	; add minimum value
	sta 	random	; value range finally is 10...41
	rts

; Read the ADC channel defined by X register and mix it in into 'random' number
RndFromAdcCh
        jsr	ADC_read        ; result is in ADCRL register
        lda	random          ; Load 'random'
        lsla                    ; Shift it up by 1 bit
        eor	ADCRL           ; XOR with ADC value
        sta	random          ; Save 'random'
        rts                     ; 'random' value remains in A register

; ===================== IT VECTORS ==========================================
#VECTORS
        org     Vreset
        dw      start           ; Program Start




