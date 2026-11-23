@echo off
::Programming
UsbdmFlashProgrammer.exe -target=hcs08 -device=MC9S08DZ60 -program -erase=Selective -security:unsecured -execute prg.s19
echo Success.
