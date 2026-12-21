Start-up drive mode 1.5 for Skoda Amundsen MIB2 STD, firmware MST2_EU_SK_ZR_P0480T only.

What it does
  Each time the ignition is switched on, the unit asks the car for one fixed drive mode,
  three times: 10, 25 and 45 seconds after ignition-on. Nothing is sent while the ignition is off.
  Timing is counted by the module itself and does not depend on the unit's clock.

Install
  Copy toolbox.sh and the drivemode folder to the top folder of the Toolbox SD card
  (delete older copies first). In the Toolbox: Tools > "Run toolbox.sh script from the root
  of the Toolbox drive". Then use "Reboot unit".

drivemode/mode.txt holds one word:
  install    installs or updates the module and the menu, and sets the start-up setting
  check      reports the state and copies the module's log to drivemode/unit_log.txt; changes nothing
  uninstall  puts the factory start script back and removes the module and the menu

drivemode/startmode.txt is the setting written at install:
  eco, normal, sport, individual or off

Menu
  Green engineering menu > Toolbox main screen > drive_mode.
  A choice applies from the next time the ignition is switched on.

Switching it off without the Toolbox
  Put an empty file named drivemode_off.txt in the top folder of either SD card.
  The unit then starts exactly as the factory start script does.

Built-in guard
  If a start with the module does not complete, the next start runs without it.
  After two failed starts in a row the module stays off until a mode is picked in the menu
  or install is run again.
