# Skoda MIB2 Tools

Add-ons for the Skoda Amundsen MIB2 Standard head unit (TechniSat/Preh), developed on a 2019 Octavia vRS.

> **One firmware only: `MST2_EU_SK_ZR_P0480T`, 8 inch screen.** Everything here was made for that exact build and has been run on a single car. Do not use it on anything else.

| Folder | What it is |
| --- | --- |
| [`startup-drive-mode/`](startup-drive-mode/) | Sets your chosen drive mode (Eco by default) every time the ignition comes on, instead of the car starting in Normal |
| [`themes/black/`](themes/black/) | A flat black restyle of the screen theme |

Both are installed with the [MIB STD2 Toolbox](https://github.com/olli991/mib-std2-pq-zr-toolbox), which must already be on the unit, and an SD card.

---

## Start-up drive mode

### Why

On these cars the drive mode (Eco / Normal / Sport / Individual) goes back to Normal at every ignition cycle. Owners report this as a behaviour of the car's gateway on 2018–2019 models, changeable only with dealer-level tools. The head unit, however, is allowed to request a drive mode: that is what happens when you tap a mode on its screen. This add-on makes that request for you after each start.

### What it does

- Waits for the ignition to come on.
- Asks the car for the configured mode three times: 10, 25 and 45 seconds after ignition-on.
- Does nothing while the ignition is off.
- Repeats at every ignition-on, whether the head unit has just booted or was already running.

### Status (version 1.5)

| Situation | Result on the test car |
| --- | --- |
| Restart within a minute or so (head unit still running) | Works |
| Start after a few minutes (head unit reboots, logo shown) | Works |
| Start after hours parked and locked | Failed in earlier versions. 1.5 contains a fix for the cause found; **not yet confirmed on the car** |
| "Component protection active" message | Seen on cold starts with an earlier version that could send a burst of requests. 1.5 cannot send bursts. **Not yet confirmed gone** |

It does **not** remember the last mode you chose. It sets one fixed mode at each start.

### Install

1. Copy the contents of `startup-drive-mode/` (`toolbox.sh` and the `drivemode` folder) to the top folder of the Toolbox SD card. Delete any older `toolbox.sh` and `drivemode` folder first.
2. Open `drivemode/mode.txt` on the card and make sure it says `check`.
3. On the unit, open the Toolbox: Tools → "Run toolbox.sh script from the root of the Toolbox drive". In `check` mode this only reports and changes nothing.
4. Read `drivemode/log.txt` on the card. It should say the compare self-test is `PASS` and that the start script and module list on the unit are `factory`. If it does not, stop.
5. Change the word in `drivemode/mode.txt` to `install` and run it again. Keep the ignition on and the card in until the result line appears.
6. Use the Toolbox's "Reboot unit".

`drivemode/mode.txt` accepts three words:

| Word | What the script does |
| --- | --- |
| `check` | Reports the state and copies the module's log to `drivemode/unit_log.txt`. Changes nothing |
| `install` | Backs up the start script to the card, installs or updates the module and the menu, sets the start-up mode |
| `uninstall` | Puts the factory start script back and removes the module and the menu |

### Choosing the mode

- **Before installing:** put one word in `drivemode/startmode.txt`: `eco`, `normal`, `sport`, `individual` or `off`.
- **On the unit:** the installer adds a screen named `drive_mode` to the Toolbox's main screen in the green engineering menu, with entries for each mode, "Do not change mode at start", and "Show start-up drive mode".
- **Over telnet:** `echo sport > /tsd/var/drivemode/mode.txt`

A change applies from the next time the ignition is switched on.

### Risks

This changes the script that starts the head unit's screen software. If that goes wrong the screen may not start, and the Toolbox menu lives in that software.

What protects you:

- **Byte-for-byte checks.** The installer only touches a unit whose start script and module list are identical to the factory files for this firmware, and verifies every file it writes.
- **Automatic guard.** If a start with the module does not complete, the next start runs without it. After two such starts in a row the module stays off until you pick a mode in the menu or run `install` again.
- **Off switch that needs no menu.** An empty file named `drivemode_off.txt` in the top folder of either SD card makes the unit start with exactly the factory command line.
- **Uninstall.** Restores the factory start script.

What does not:

- It has run on one unit only.
- Sending drive-mode requests from an add-on is not something the manufacturer intended. A possible link to the "component protection" message has not been ruled out.
- If the unit ever fails to start and you cannot reach the Toolbox, recovery means a firmware reinstall.

### Limits

- A different mode you select in the first 45 seconds after ignition-on may be switched back.
- It does not know whether the car accepted the request.

### Troubleshooting

Run the card with `mode.txt` set to `check` and read `drivemode/unit_log.txt`. A normal start looks like this:

```
==== drivemode 1.5
listening: ignition yes
ignition: off
ignition: on
ignition on: setting is eco, three requests planned
request sent for profile 5
request sent for profile 5
request sent for profile 5
```

With telnet (enable it in the Toolbox), these commands only read:

```
grep -c "drivemode mod" /tsd/hmi/runHMI.sh     # 2 = start script patched, 0 = factory
pidin arg | grep -c drivemode.jar              # 1 = module loaded on this start
ls -l /tsd/var/drivemode                       # files named off or failed1 = the guard has tripped
tail -40 /tsd/var/drivemode/log.txt
```

The numbers at the start of each log line are the unit's clock in seconds. After a long stay they may begin in 2013 and jump to the present; that is expected.

### How it works

The unit's screen software is Java (IBM J9) on QNX. Its start script loads ordinary `.jar` files, and a text file lists the modules to start. The installer adds one small module (`drivemode.jar`), a second module list that includes it, and a start script with one guarded block that selects them. When the guard or the off switch says no, the unit starts with exactly the factory command line.

The module asks the car for a mode through the same internal service the built-in drive-mode screen uses, and listens to the ignition signal to know when.

### Files

| File | Purpose |
| --- | --- |
| `toolbox.sh` | The installer |
| `drivemode/mode.txt` | What the installer should do |
| `drivemode/startmode.txt` | The start-up mode written at install |
| `drivemode/drivemode.jar` | The module |
| `drivemode/runHMI_factory.sh`, `drivemode/bundles_factory.properties` | Factory start script and module list for this firmware, used for the byte-for-byte checks and for uninstall |
| `drivemode/runHMI_drivemode.sh`, `drivemode/bundles_drivemode.properties` | The same two files with the module added |
| `drivemode/menu/` | Scripts behind the menu entries |

---

## Black theme

![Media screen with the black theme](themes/black/screenshot.png)

A flat, black restyle of the 8 inch theme. It replaces pictures only; layout, fonts and text colours are part of the unit's software and stay as they are.

### What changes

- **Backgrounds** become plain black. The line-floor texture, the notch under the clock and the status-bar line are gone.
- **Ambient glow and the drive-mode band** (the red or green strip above the bottom tabs) are removed.
- **Home menu tiles** become flat rounded cards with white line icons; the selected tile is solid blue.
- **Transport and arrow buttons** are solid white glyphs.
- **Source tiles** (Bluetooth, USB, SD and so on) are flat dark rounded cards.
- **Lists, bars and cards** are flat dark fills; the selected row is blue.
- The factory green "active" colour becomes blue.

Flags, scenery photos and third-party marks (Android Auto, Apple CarPlay, MirrorLink and similar) are left as they are.

### Install

1. On the Toolbox SD card, create the folders `custom/skins/` in the top folder if they are not there.
2. Copy the `skin2` folder from `themes/black/` into it, so the card has `custom/skins/skin2/images.mcf`.
3. On the unit, open the Toolbox: customization → skins → "Copy images.mcf, ambienceColorMap.res and texts from /custom/skins".
4. "Reboot unit".

To go back, use "Restore images.mcf, ambienceColorMap.res and texts from /backup" on the same screen. The Toolbox makes that backup when it copies.

### Known rough spots

- The AUX source tile has a faint leftover edge on its right side.
- The amber icons on the bottom tab bar are unchanged.
- Some pictures shared by all themes keep the factory look.

---

## Disclaimer

Use at your own risk. This is a hobby project tested on one car, provided as is with no warranty. Changing your head unit's software can stop it working and may affect your warranty.

Not affiliated with Skoda, Volkswagen, TechniSat or Preh. Depends on, and does not modify, the [MIB STD2 Toolbox](https://github.com/olli991/mib-std2-pq-zr-toolbox) by olli991.
