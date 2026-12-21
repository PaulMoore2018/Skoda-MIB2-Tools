#!/bin/sh
# Start-up drive mode installer for MIB2 STD (TechniSat/Preh), firmware MST2_EU_SK_ZR_P0480T only.
# Run from the MIB STD2 Toolbox: Tools > "Run toolbox.sh script from the root of the Toolbox drive".
# The single word in drivemode/mode.txt selects what happens:  check | install | uninstall
# Uses only commands seen working on this unit (no expr, cksum, dirname, tr or tar).
# Files are verified byte for byte against reference copies in the drivemode folder on the card.

DEV=/dev/hd0t177
HMI=${DM_HMI:-/tsd/hmi}
VAR=${DM_VAR:-/tsd/var/drivemode}
RUN=$HMI/runHMI.sh
BUN=$HMI/HMI/config/bundles.properties
T_JAR=$HMI/HMI/jar/drivemode.jar
T_BUN=$HMI/HMI/config/bundles_drivemode.properties

D=""
for m in /media/mp000 /media/mp001 /media/mp002 /media/mp003 ${DM_CARD}; do
  [ -f "$m/drivemode/mode.txt" ] && D=$m
done
if [ -z "$D" ]; then echo "drivemode folder not found on any card"; exit 1; fi
M="$D/drivemode"
LOG="$M/log.txt"
F_RUN="$M/runHMI_factory.sh"
N_RUN="$M/runHMI_drivemode.sh"
F_BUN="$M/bundles_factory.properties"
N_BUN="$M/bundles_drivemode.properties"
N_JAR="$M/drivemode.jar"
BK="$M/backup"
ESD=${DM_ESD:-/tsd/etc/persistence/esd}
T_ESD=$ESD/drivemode.esd
MENU_FILES="dm_eco.sh dm_normal.sh dm_sport.sh dm_individual.sh dm_off.sh dm_show.sh"
RW=0

log() { echo "$*"; echo "$*" >> "$LOG"; }
same() { cmp "$1" "$2" > /dev/null 2>&1; }
to_ro() {
  if [ "$RW" = 1 ]; then
    sync
    [ -n "$DM_TEST" ] || mount -t qnx6 -o remount,ro $DEV / >> "$LOG" 2>&1
    RW=0
    log "system partition set back to read-only"
  fi
}
fail() { log "STOPPED: $*"; to_ro; log "result: FAILED, nothing further was changed"; exit 1; }
trap 'to_ro' 0 1 2 15
root_is_expected() { [ -n "$DM_TEST" ] && return 0; mount 2>/dev/null | grep "$DEV on / " > /dev/null 2>&1; }
cmp_works() {
  echo abc > "$M/.t1"; echo abc > "$M/.t2"; echo abd > "$M/.t3"
  R=1
  if same "$M/.t1" "$M/.t2"; then if same "$M/.t1" "$M/.t3"; then R=1; else R=0; fi; fi
  rm -f "$M/.t1" "$M/.t2" "$M/.t3"
  return $R
}
card_files_ok() {
  for f in "$F_RUN" "$N_RUN" "$F_BUN" "$N_BUN" "$N_JAR"; do
    [ -s "$f" ] || fail "file missing or empty on card: $f"
  done
  same "$F_RUN" "$N_RUN" && fail "card files are mixed up (start scripts identical)"
  grep "drivemode mod (start)" "$N_RUN" > /dev/null 2>&1 || fail "card start script is not the patched one"
  grep "drivemode" "$F_RUN" > /dev/null 2>&1 && fail "card factory start script is not the factory one"
  grep "mod.drivemode.Activator" "$N_BUN" > /dev/null 2>&1 || fail "card module list is not the patched one"
}
to_rw() {
  if [ -n "$DM_TEST" ]; then RW=1; return 0; fi
  root_is_expected || fail "the system partition is not $DEV as expected"
  mount -t qnx6 -o remount,rw $DEV / >> "$LOG" 2>&1 || fail "could not make the system partition writable"
  RW=1
  if echo x > "$HMI/HMI/jar/.dm_wtest" 2>/dev/null; then rm -f "$HMI/HMI/jar/.dm_wtest"; else fail "partition did not become writable"; fi
  log "system partition is writable"
}
put() {   # $1 = verified file on card, $2 = place on unit; copy beside it, compare, then move into place
  rm -f "$2.dm-new"
  cp "$1" "$2.dm-new" >> "$LOG" 2>&1 || { rm -f "$2.dm-new"; fail "copy to unit failed: $2"; }
  same "$1" "$2.dm-new" || { rm -f "$2.dm-new"; fail "copy on unit does not match: $2"; }
  chmod 777 "$2.dm-new" 2>/dev/null
  mv "$2.dm-new" "$2" >> "$LOG" 2>&1 || { rm -f "$2.dm-new"; fail "could not move into place: $2"; }
  same "$1" "$2" || fail "file in place does not match: $2  (run uninstall)"
}
state() {
  if same "$RUN" "$F_RUN"; then S_RUN=factory; elif same "$RUN" "$N_RUN"; then S_RUN=patched; else S_RUN=other; fi
  if same "$BUN" "$F_BUN"; then S_BUN=factory; else S_BUN=other; fi
}
fetch_log() {
  if [ -f "$VAR/log.txt" ]; then cp "$VAR/log.txt" "$M/unit_log.txt" 2>> "$LOG" && log "module log copied to card: drivemode/unit_log.txt"; else log "no module log on the unit yet"; fi
  log "-- state folder on unit ($VAR)"
  ls -l "$VAR" >> "$LOG" 2>&1
  for f in off failed1 starting sending; do [ -f "$VAR/$f" ] && log "  marker present: $f"; done
  [ -f "$VAR/mode.txt" ] && { read UM < "$VAR/mode.txt"; log "  start-up mode on unit: $UM"; }
}

menu_plan() {   # works out, from the Toolbox's own menu files on the unit, how a menu entry must be written
  MENU_OK=0
  [ -f "$ESD/mibstd2-skins.esd" ] && [ -f "$ESD/mibstd2-main.esd" ] || { log "menu: Toolbox menu files not found, menu skipped"; return; }
  cp "$ESD/mibstd2-skins.esd" "$M/ref_skins_esd.txt" 2>/dev/null
  cp "$ESD/mibstd2-main.esd" "$M/ref_main_esd.txt" 2>/dev/null
  PFX=`grep "value" "$ESD/mibstd2-skins.esd" | grep "scripts/" | head -1 | sed 's/".*//'`
  case "$PFX" in
    *value*sys*) ;;
    *) log "menu: script entry format not recognised, menu skipped"; return ;;
  esac
  set -- `grep "^screen" "$ESD/mibstd2-main.esd" | head -1`
  PARENT="$2"
  case "$PARENT" in
    ""|*[!a-zA-Z0-9_+-]*) log "menu: Toolbox main screen name not recognised, menu skipped"; return ;;
  esac
  for f in $MENU_FILES; do [ -s "$M/menu/$f" ] || { log "menu: $f missing on card, menu skipped"; return; }; done
  MENU_OK=1
  log "menu: entry format '$PFX', parent screen '$PARENT'"
}
entry() { echo ""; echo "script"; echo "$PFX\"$ESD/scripts/$1\""; echo "   label \"$2\""; }
menu_build() {  # writes the menu file on the card first
  G="$M/drivemode.esd"
  {
    echo "screen drive_mode $PARENT"
    entry dm_show.sh "Show start-up drive mode"
    entry dm_eco.sh "Start in Eco"
    entry dm_normal.sh "Start in Normal"
    entry dm_sport.sh "Start in Sport"
    entry dm_individual.sh "Start in Individual"
    entry dm_off.sh "Do not change mode at start"
  } > "$G"
  [ -s "$G" ] || { MENU_OK=0; log "menu: could not write menu file on card, menu skipped"; }
}
menu_install() {  # call only while the system partition is writable
  [ "$MENU_OK" = 1 ] || return
  [ -d "$ESD/scripts" ] || { log "menu: scripts folder missing, menu skipped"; return; }
  for f in $MENU_FILES; do put "$M/menu/$f" "$ESD/scripts/$f"; done
  rm -f "$ESD/scripts/dm_remember.sh"
  put "$M/drivemode.esd" "$T_ESD"
  log "menu: installed (screen 'drive_mode' under '$PARENT')"
}
menu_remove() { rm -f "$T_ESD" "$ESD/scripts/dm_remember.sh"; for f in $MENU_FILES; do rm -f "$ESD/scripts/$f"; done; }

MODE=unknown
read RAWMODE < "$M/mode.txt"
case "$RAWMODE" in
  install*)   MODE=install ;;
  uninstall*) MODE=uninstall ;;
  check*)     MODE=check ;;
esac
echo "" >> "$LOG"
log "==== drive mode installer: mode=$MODE  `date 2>/dev/null` ===="
log "card folder: $M"

case "$MODE" in
check)
  if cmp_works; then log "compare self-test: PASS"; else log "compare self-test: FAIL (install will refuse)"; fi
  root_is_expected && log "system partition: $DEV on / as expected" || log "system partition: NOT as expected"
  state
  log "start script on unit: $S_RUN"
  log "module list on unit: $S_BUN"
  [ -f "$T_JAR" ] && log "module file on unit: present" || log "module file on unit: absent"
  [ -f "$T_BUN" ] && log "module list copy on unit: present" || log "module list copy on unit: absent"
  [ -f "$T_ESD" ] && log "menu file on unit: present" || log "menu file on unit: absent"
  menu_plan
  ls -l "$RUN" "$BUN" "$T_JAR" "$T_BUN" >> "$LOG" 2>&1
  fetch_log
  log "result: CHECK DONE, nothing on the unit was changed"
  ;;
install)
  cmp_works || fail "the unit's compare command did not pass its self-test"
  card_files_ok
  [ -f "$RUN" ] || fail "start script not found on unit"
  state
  [ "$S_BUN" = factory ] || fail "the unit's module list is not the factory P0480T file"
  [ "$S_RUN" = other ] && fail "the unit's start script is neither the factory P0480T file nor this mod"
  mkdir "$BK" 2>/dev/null
  if [ "$S_RUN" = factory ]; then
    cp "$RUN" "$BK/runHMI.sh.part" >> "$LOG" 2>&1 || fail "could not write backup to card"
    same "$RUN" "$BK/runHMI.sh.part" || { rm -f "$BK/runHMI.sh.part"; fail "backup does not match"; }
    mv "$BK/runHMI.sh.part" "$BK/runHMI.sh" || fail "could not finish backup"
    sync
    log "original start script backed up to card and verified"
  else
    log "start script is already this mod: refreshing module files and settings"
  fi
  # settings first (they live on the always-writable data partition and do nothing by themselves)
  mkdir "$VAR" 2>/dev/null
  [ -d "$VAR" ] || fail "could not create $VAR"
  rm -f "$VAR/off" "$VAR/failed1" "$VAR/starting" "$VAR/sending" "$VAR/last.txt"
  if [ -s "$M/startmode.txt" ]; then cp "$M/startmode.txt" "$VAR/mode.txt" >> "$LOG" 2>&1; else echo eco > "$VAR/mode.txt"; fi
  read UM < "$VAR/mode.txt"; log "start-up mode set to: $UM"
  menu_plan
  [ "$MENU_OK" = 1 ] && menu_build
  to_rw
  menu_install
  put "$N_JAR" "$T_JAR"
  put "$N_BUN" "$T_BUN"
  put "$N_RUN" "$RUN"          # last: until this step the unit starts exactly as before
  sync
  to_ro
  same "$N_RUN" "$RUN" && same "$N_JAR" "$T_JAR" && same "$N_BUN" "$T_BUN" || fail "final verification failed (run uninstall)"
  log "result: INSTALLED. Use 'Reboot unit' in the toolbox."
  ;;
uninstall)
  cmp_works || fail "the unit's compare command did not pass its self-test"
  [ -s "$F_RUN" ] || fail "factory start script missing on card"
  grep "drivemode" "$F_RUN" > /dev/null 2>&1 && fail "card factory start script is not the factory one"
  fetch_log
  state
  if [ "$S_RUN" = factory ] && [ ! -f "$T_JAR" ] && [ ! -f "$T_BUN" ] && [ ! -f "$T_ESD" ]; then
    rm -rf "$VAR"
    log "result: unit already has the factory start script, nothing to do"; exit 0
  fi
  [ "$S_RUN" = other ] && fail "the unit's start script is neither the factory file nor this mod; left untouched"
  to_rw
  [ "$S_RUN" = patched ] && put "$F_RUN" "$RUN"
  rm -f "$T_JAR" "$T_BUN"
  menu_remove
  sync
  to_ro
  rm -rf "$VAR"
  same "$F_RUN" "$RUN" || fail "start script is not the factory file after restore"
  log "result: UNINSTALLED. The start script is the factory file again. Restart the unit."
  ;;
*)
  fail "unknown word in drivemode/mode.txt (use check, install or uninstall)"
  ;;
esac
exit 0
