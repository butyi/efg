# Effi's Farewell Gift (efg)

![animation](efg.gif)

## Introduction

Unfortunately, Effi is leaving the team.

We decided to give her a present that would remind her of our team and the work she did here.

The idea, suggested by our team member Kristóf, was to create something related to the
animated GIFs she frequently watched while developing her tool and running calculations.

I decided to build a circuit with a small microcontroller MC9S08 equipped with a 0.96-inch 128 x 64 pixel OLED display.
This is perfectly suitable for displaying a greeting message and imitating animated GIFs.

## Greeting Screens

Display sequence concept is:

- Display the team logo
- Display a special tribute message
- Play the animation endlessly
- Freeze the animation sometimes intentionally

The last item is about, the animation was sometimes frozen and that always made Effi crazy. 
We wanted to emulate the frozen animation as well for joke.

## Image Processing

Since OLED display pixels have 	no grayscale levels, only ON and OFF states, an image must first be converted to black and white using a well-defined threshold level and then resized to the display resolution (128 x 64 pixels in my case). This is done by picture.php.

I had already written routines for displaying characters on the graphics display. These routines send a series of I²C commands for each character. Therefore, the easiest solution was to generate the same kind of I²C command sequences for each 8 x 8 pixel block of the image. This is also handled by picture.php.

The generated file containing the I²C commands can then be included in the firmware, and the image can easily be displayed by calling DISP_image.

## Hardware

Since the only peripheral is the OLED display, the internal RC clock is sufficient.

A 0.96-inch, 128 x 64 pixels OLED display is connected to the microcontroller through an I²C interface.

Power to microcontroller and display is supplied through a simple USB cable. The microcontroller is 5 V compatible, so no additional power supply circuitry is needed.

The following components are required on the microcontroller board:

- Microcontroller itself
- MCU supply capacitor (1 µF)
- Reset pull-up resistor (10 kΩ) and filter capacitor (1 µF)
- Debug pin pull-up resistor (10 kΩ)

![sch](efg_sch.png)

Since the component count is so low, I used an LQFP32 Joker board.

![board](board.jpg)

The display is connected to the board using four wires (GND, 5 V, clock, and data).

![system](system.jpg)

## Software

The software is written entirely in assembly language. Only the absolutely necessary code has been included.

To understand the description below, you may need to refer to the relevant sections of the
[processor reference manual](https://www.nxp.com/docs/en/data-sheet/MC9S08DZ60.pdf).

### Central Processing Unit (S08CPUV3)

For details about the assembly instructions, refer to 
[HCS08RMV1.pdf](https://github.com/butyi/sci2can/raw/master/hw/HCS08RMV1.pdf).

### Initialization

The stack, ports, and required peripherals are initialized one by one.
Next, the splash screen, tribute message, and animation image are displayed.

### Main Loop

The main loop controls the SSD1306 hardware horizontal scrolling function.
Scrolling can be started, stopped, and configured for different speeds.
The main loop simply waits asynchronously for the scrolling operation to finish.
To prevent timing errors from accumulating, the animation is always restarted by
redrawing the image at its initial position.

Frozen animation effect is simulated by deliberately using incorrect animation
settings, with some parameters determined by random values.

### Interrupt Routine

Only the I²C interrupt is used, ensuring fast transmission of the command sequence.

### Compilation

- Download assembler from [aspisys.com](http://www.aspisys.com/asm8.htm).
  Alternatively, run asm8 prg.asm on Linux or asm8.exe prg.asm on Windows.
- Check out the repository.
- Run bash script `./c` on Linux or `./c.bat` on Windows. 
  Compiler can directly be called by running `asm8 prg.asm` on Linux, `asm8.exe prg.asm` on Windows.
- The resulting prg.s19 file is now ready to be downloaded to the microcontroller.

### Programming

I used an inexpensive USBDM hardware interface, which I bought on eBay for around €10.
Just search for "USBDM S08".
USBDM provides free software tools for programming S08 microcontrollers.
You can download the package from [SourceForge](https://sourceforge.net/projects/usbdm/).

After installing the package, you will find flash programming tools for several target controller families, including the S08 family.

It is much more convenient and faster to start the programming process from the command line.
Just run bash script `./p` on Linux or `p.bat` on Windows.

## License

This project is free to use. You can do whatever you want with it. (= MIT License)

As a Linux user, I have benefited enormously from many free and open-source projects. I am happy if I can give something back to the community.

## Keywords

Motorola, Freescale, NXP, MC68HC9S08DZ60, 68HC9S08DZ60, HC9S08DZ60, MC9S08DZ60,
9S08DZ60, HC9S08DZ48, HC9S08DZ32, HC9S08DZ, 9S08DZ, UART, RS232, SSD1306

###### 2026 – Janos BENCSIK