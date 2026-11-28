; =============================================================================
; 0.96" OLED display with SSD1306 driver IC 
; =============================================================================

#RAM
charnum         ds      1
DISP_cmd_al     ds      10

#XRAM
DISP_buff       ds      10


SPEED_2         equ     $07
SPEED_3         equ     $04
SPEED_4         equ     $05
SPEED_5         equ     $00
SPEED_25        equ     $06
SPEED_64        equ     $01
SPEED_128       equ     $02
SPEED_256       equ     $03

CONTRAST_OFF      equ     $00   ; 0% = Off
CONTRAST_HALF     equ     $3F   ; 25%
CONTRAST_ON       equ     $7F   ; 50%

; ===================== Sub-Routines ==========================================
#ROM
ssd1306_beg
; ------------------------------------------------------------------------------
; Initialize display
DISP_init
        mov     #$78,IICA       ; Device byte of slave IC (Addr=100b)
        ldhx    #DISP_init_al   ; Load address of action list
        jsr     IIC_ec          ; Execute action list
        bsr     IIC_wfe         ; Wait until the action queue is empty
        rts        


; Set display memory pointer to defined character position
;  Position is in A. Low nibble: Column (0-15), High nobble: Row (0-7)
DISP_pos
        psha
        lda     #$07    ; Write, 7 bytes
        sta     DISP_buff     
        clra            ; Co=0 (continuous), D/C#=0 (next bytes are commands)
        sta     DISP_buff+1     
        lda     #$21    ; Set Column Address (x)
        sta     DISP_buff+2
        lda     1,sp    ; X pos calculation
        and     #$0F    ; Mask column number
        lsla
        lsla
        lsla            ; *8 to convert character pos to pixel pos
        sta     DISP_buff+3     
        lda     #$7F    ; end X pos (end of line)
        sta     DISP_buff+4     
        lda     #$22    ; Set Page Address (y)
        sta     DISP_buff+5     
        pula            ; Y pos calculation
        and     #$70    ; Mask row number
        nsa             ; /16 to convert character pos to pixel pos
        sta     DISP_buff+6     
        lda     #$07    ; end page
        sta     DISP_buff+7
        lda     #$00    ; end action list
        sta     DISP_buff+8
        pshh
        pshx
        ldhx    #DISP_buff
        jsr     IIC_ec          ; Execute action list
        bsr     IIC_wfe         ; Wait until the action queue is empty
        pulx
        pulh
        rts

; Prints a text from the defined character position
; Parameters: 
;  Position in A. Low nibble: High nobble: Row (0-7), Column (0-15)
;  String address in HX
DISP_print
        bsr     DISP_off
        bsr     DISP_pos        ; Go to character position
        clr     charnum
DISP_p_nc                       ; Convert string letters to actions (Next Char)
        lda     charnum
        cmp     #128
        beq     DISP_p_exit     ; Exit when full display was updated with letters
        lda     ,x              ; load letter
        beq     DISP_p_exit     ; Exit when end of string
        pshh
        pshx
        and     #$7F            ; Mask only printable characters
        ldx     #11
        mul                     ; Now XA contains offset in fonttab
        pshx                    ; Save offset high byte
        add     #fonttab&255    ; Add low byte of address of fonttab 
        tax                     ; Address low into X
        pula                    ; Get offset high byte
        adc     #fonttab/256    ; Add high byte of address of fonttab 
        psha
        pulh                    ; Address high into H
        jsr     IIC_ec          ; Execute action list (print string)
        jsr     IIC_wfe         ; Wait until the action queue is empty
        pulx
        pulh
        aix     #1              ; Point to next character
        inc     charnum
        bra     DISP_p_nc
DISP_p_exit
        bsr     DISP_on
        rts

; ------------------------------------------------------------------------------
; Print image positioned and sized on character based 
; Image address in HX. Position and size are defined by arrays located by HX.
DISP_image
        lda     ,x              ; Load first byte as character position
        cmp     #$FF            ; compare to special "end" byte
        beq     di_end          ; If no more sprite, return
        bsr     DISP_pos        ; Go to character position
        pshh                    ; Save HX
        pshx
        aix     #1              ; Jump to first action list byte
        jsr     IIC_ec          ; Execute action list (print string)
        jsr     IIC_wfe         ; Wait until the action queue is empty
        pulx
        pulh                    ; Restore HX
        aix     #12             ; Jump pointer to next sprite
        bra     DISP_image
di_end
        rts

; ------------------------------------------------------------------------------
; Display control commands 

DISP_off
        mov     #$AE,DISP_cmd_al+2 ; Display Off
        bra     DISP_cmd

DISP_on
        mov     #$AF,DISP_cmd_al+2 ; Display On
        bra     DISP_cmd

DISP_scroll_start
        mov     #$2F,DISP_cmd_al+2 ; Start Scroll
        bra     DISP_cmd

DISP_scroll_stop
        mov     #$2E,DISP_cmd_al+2 ; Stop Scroll
        bra     DISP_cmd

DISP_entire_on
        mov     #$A5,DISP_cmd_al+2 ; Entire Display ON
        bra     DISP_cmd

DISP_entire_off
        mov     #$A4,DISP_cmd_al+2 ; Resume to RAM content
        bra     DISP_cmd

DISP_invert_on
        mov     #$A7,DISP_cmd_al+2 ; Inverse Display
        bra     DISP_cmd

DISP_invert_off
        mov     #$A6,DISP_cmd_al+2 ; Normal Display
        bra     DISP_cmd

DISP_seg_remap
        mov     #$A1,DISP_cmd_al+2 ; Segment Remap
        bra     DISP_cmd

DISP_seg_normal
        mov     #$A0,DISP_cmd_al+2 ; Segment Normal
        bra     DISP_cmd

DISP_com_scan_inc
        mov     #$C0,DISP_cmd_al+2 ; COM Scan Normal
        bra     DISP_cmd

DISP_com_scan_dec
        mov     #$C8,DISP_cmd_al+2 ; COM Scan Remapped
        bra     DISP_cmd

DISP_display_offset_0
        mov     #$D3,DISP_cmd_al+2 ; Set Display Offset command

DISP_cmd
        mov     #$02,DISP_cmd_al   ; Length of action list
        clr     DISP_cmd_al+1      ; Command mode
        clr     DISP_cmd_al+3      ; Closer zero
        psha
        pshhx
        ldhx    #DISP_cmd_al
        jsr     IIC_ec             ; Execute action list
        jsr     IIC_wfe            ; Wait until the action queue is empty
        pulhx
        pula
        rts

DISP_scroll_speed
        sta     DISP_cmd_al+5      ; Frame interval: 2 frames (fastest)
        ; Horizontal scroll setup (RIGHT), NOT STARTED
        mov     #$08,DISP_cmd_al
        clr     DISP_cmd_al+1      ; Command mode
        mov     #$26,DISP_cmd_al+2      ; Right horizontal scroll
        mov     #$00,DISP_cmd_al+3      ; Dummy byte
        mov     #$00,DISP_cmd_al+4      ; Start page: PAGE0
        mov     #$07,DISP_cmd_al+6      ; End page: PAGE7
        mov     #$00,DISP_cmd_al+7      ; Dummy byte
        mov     #$FF,DISP_cmd_al+8      ; Dummy byte
        clr     DISP_cmd_al+9           ; Closer zero
        pshhx
        ldhx    #DISP_cmd_al
        jsr     IIC_ec             ; Execute action list
        jsr     IIC_wfe            ; Wait until the action queue is empty
        pulhx
        rts

DISP_consrast
        sta     DISP_cmd_al+3      ; Contrast value
        ; Horizontal scroll setup (RIGHT), NOT STARTED
        mov     #$03,DISP_cmd_al
        clr     DISP_cmd_al+1      ; Command mode
        mov     #$81,DISP_cmd_al+2      ; SETCONTRAST
        clr     DISP_cmd_al+4           ; Closer zero
        pshhx
        ldhx    #DISP_cmd_al
        jsr     IIC_ec             ; Execute action list
        jsr     IIC_wfe            ; Wait until the action queue is empty
        pulhx
        rts


; ------------------------------------------------------------------------------
; Initialize display action list. See SSD1306.pdf page 64.
DISP_init_al
        db      $20     ; Write, 32 bytes
        db      $00     ; Co=0 (continuous), D/C#=0 (commands)
        db      $AE     ; Display OFF
        db      $00     ; Set low column address
        db      $10     ; Set high column address
        db      $20     ; Set Memory Addressing Mode
        db      $00     ; Horizontal Addressing Mode
        db      $B0     ; Set Page Start Address (P0)
        db      $A8     ; Set multiplex ratio
        db      $3F     ; Multiplex ratio = 64
        db      $D3     ; Set display offset
        db      $00     ; No offset
        db      $40     ; Set display start line 0
        db      $A1     ; Segment remap
        db      $C8     ; COM scan direction
        db      $DA     ; COM pins configuration
        db      $12
        db      $81     ; Contrast control
        db      $00     ; Off (to be faded in after drawn)
        db      $A4     ; Disable entire display ON
        db      $A6     ; Normal display
        db      $D5     ; Display clock
        db      $80
        db      $8D     ; Charge pump
        db      $14
        db      $2E     ; Stop scrolling

        ; Horizontal scroll setup (RIGHT), NOT STARTED
        db      $26     ; Right horizontal scroll
        db      $00     ; Dummy byte
        db      $00     ; Start page: PAGE0
        db      $00     ; Frame interval: 5 frames
        db      $07     ; End page: PAGE7
        db      $00     ; Dummy byte
        db      $FF     ; Dummy byte

        db      $00     ; Final Stop


        db      $21     ; Write, 33 bytes
        ; Horizontal scroll setup (RIGHT), NOT STARTED
        db      $26     ; Right horizontal scroll
        db      $00     ; Dummy byte
        db      $00     ; Start page: PAGE0
        db      $07     ; Frame interval: 2 frames (fastest)
        db      $07     ; End page: PAGE7
        db      $00     ; Dummy byte
        db      $FF     ; Dummy byte

ssd1306_len     equ     $-ssd1306_beg

