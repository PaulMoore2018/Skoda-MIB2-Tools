#!/bin/ksh
# Start-up drive mode: sets what the unit asks the car for each time the ignition is switched on.
D=/tsd/var/drivemode
if [ ! -d $D ]; then echo "Start-up drive mode is not installed."; exit 1; fi
echo individual > $D/mode.txt
rm -f $D/off $D/failed1
read M < $D/mode.txt
echo "Start-up drive mode is now: $M"
echo "It applies from the next time the ignition is switched on."
