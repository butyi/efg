; =============================================================================
; Team farewell gift gadget based on the 9S08DZ60 board.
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
random	ds      1       ; random number determining the duration of the frozen animation
loopcnt	ds      1       ; number of normal animations before a frozen animation


; ====================  PROGRAM START  ========================================
#ROM
start:
        sei                     ; disable interrupts

        ldhx    #XRAM_END       ; H:X points to SP
        txs                     ; init Stack Pointer

        lda     #10
        jsr     sleep           ; wait to wake up hw from reset

        jsr     COP_Init        ; watchdog init
        jsr     ADC_Init        ; Initialize ADC for random number generation
        jsr     IIC_Init        ; I2C init for communication with display

        mov	#$21,random     ; Initial duration of the frozen animation
        mov	#1,loopcnt      ; Number of normal animations before the first freeze

        cli

        ; Initialize debug LED
        mov     #PIN6_,PTA      ; Turn on the LED connected to PTA6
        mov     #PIN6_,DDRA     ; PTA6 output

        ; Print display
        jsr     IIC_wfe         ; Wait until the action queue is empty
        jsr     DISP_init       ; Initialize display

        lda     #10
        jsr     sleep

        ldhx    #logo
        jsr     DISP_image	; Draw the splash screen

        jsr     DISP_fadein

        lda     #100
        jsr     sleep           ; Splash screen duration

        jsr     DISP_fadeout

        ldhx    #startscreen    ; Display text information
        clra                    ; Left top corner of display 
        jsr     DISP_print      ; Print string

        jsr     DISP_fadein

        lda     #150
        jsr     sleep           ; Text info duration

        jsr     DISP_fadeout

        ldhx    #truck
        jsr     DISP_image      ; Draw the truck

        jsr     DISP_fadein

; ====================  MAIN LOOP  ========================================
main

        ; Display the truck (redrawing is necessary because asynchronous delays cause it to shift over time)
        ldhx    #truck
        jsr     DISP_image

        ; Stand still
        lda     #10
        jsr     sleep

        ; Start at the slowest speed (SPEED_5)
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

        ; Accelerate to the highest speed
        lda     #SPEED_2
        jsr     DISP_scroll_speed

        lda     #81
        jsr     sleep

        ; Decelerate
        lda     #SPEED_3
        jsr     DISP_scroll_speed

        lda     #6
        jsr     sleep

        ; Decelerate
        lda     #SPEED_4
        jsr     DISP_scroll_speed

        lda     #5
        jsr     sleep

        ; Decelerate to slowest speed
        lda     #SPEED_5
        jsr     DISP_scroll_speed

        lda     #4
        jsr     sleep

        ; Stop animation
        jsr     DISP_scroll_stop

        dec	loopcnt         ; Check whether another normal animation is needed
        bne	main            ; If yes, jump back to restart the normal animation

        ; Now execute the broken animation
        ; Stand still
        lda     #10
        jsr     sleep

        ; Start at the slowest speed (SPEED_5)
        jsr     DISP_scroll_start

        lda     #4
        jsr     sleep

        ; Accelerate as in the normal animation
        lda     #SPEED_4
        jsr     DISP_scroll_speed

        lda     #5
        jsr     sleep

        ; Accelerate as in the normal animation
        lda     #SPEED_3
        jsr     DISP_scroll_speed

        lda     #6
        jsr     sleep

        ; Accelerate to the highest speed, still like normal animation
        lda     #SPEED_2
        jsr     DISP_scroll_speed

        ; Generate a random duration for the frozen animation
        jsr	GenRnd

        ; Move for a shorter time (determined by 'random') to intentionally stop before reaching the correct position
        lda     #81+6+5+4
        sub	random
        jsr     sleep

        ; freezee it to make Effi crazy
        jsr     DISP_scroll_stop

        ; Keep it stopped for the remaining duration of the normal animation
        lda     #10
        add	random
        jsr     sleep

        ; Calculate the number of normal animations from 'random'
        lda	random
        and	#$07	; Keep only 3 LSB bits (value will be 0...7)
        add	#3      ; value to be 3...10
        sta	loopcnt

        ; Start at the slowest speed (SPEED_5)
        lda     #SPEED_5
        jsr     DISP_scroll_speed

        ; Redraw to restart the animation from the beginning
        jmp	main


; ===================== ROUTINES ================================================

; Gradually decrease the contrast and then turn off the display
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

; Turn on the display and gradually increase the contrast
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

; Wait for a while. Register A determines the duration.
sleep
        psha                    ; save sleep loop counter
        ldhx    #6246         ; This value is fine-tuned to produce a delay matching the scrolling speed
sleep_l        
        jsr     KickCop         ; Update watchdog
        aix     #-1             ; HX--
        cphx    #0              ; compare with 0
        bne     sleep_l         ; If not yet zero, jump back
        pula                    ; restore sleep loop counter
        deca                    ; decrease sleep loop counter
        bne     sleep           ; Continue the sleep if sleep loop counter not yet zero
        lda     PTA             ; Toggle the debug LED at the end of each sleep call
        eor     #PIN6_
        sta     PTA
        rts


; Generate a random number between 10 and 41
; using ADC conversions of floating, unused pins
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

; Read the ADC channel specified by the X register and mix its value into the 'random' number
RndFromAdcCh
        jsr	ADC_read        ; result is in ADCRL register
        lda	random          ; Load the 'random' value
        lsla                    ; Shift it up by 1 bit
        eor	ADCRL           ; XOR with the ADC value
        sta	random          ; Store the 'random' value
        rts                     ; The 'random' value remains in the A register

; ===================== IT VECTORS ==========================================
#VECTORS
        org     Vreset
        dw      start           ; Program Start




