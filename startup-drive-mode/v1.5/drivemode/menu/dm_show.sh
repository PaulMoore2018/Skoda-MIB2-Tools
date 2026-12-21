#!/bin/ksh
# Start-up drive mode: shows the current setting and the last lines of the module's log.
D=/tsd/var/drivemode
if [ ! -d $D ]; then echo "Start-up drive mode is not installed."; exit 1; fi
M=eco
[ -f $D/mode.txt ] && read M < $D/mode.txt
echo "Start-up drive mode: $M"
[ -f $D/off ] && echo "Module is switched OFF after two failed starts. Pick a mode to switch it back on."
[ -f /media/mp000/drivemode_off.txt ] && echo "Off-switch file found on SD card 1."
[ -f /media/mp001/drivemode_off.txt ] && echo "Off-switch file found on SD card 2."
echo "Last log lines:"
tail -8 $D/log.txt 2>/dev/null
