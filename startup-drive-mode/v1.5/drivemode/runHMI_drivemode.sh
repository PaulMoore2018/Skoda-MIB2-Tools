#!/bin/sh
BASE_DIR="."
VERSION=H29.319.120

if [ '$1' ]; then
   PARAMETERS="$1"
fi

#
#VW HMI releated path
#

VWHMIBASE_DIR=$BASE_DIR/HMI
MIBJAR=$VWHMIBASE_DIR/jar
MIBLIB=$VWHMIBASE_DIR/lib
MIBCFG=$VWHMIBASE_DIR/config
VWSKINS=$BASE_DIR/Resources
IFSDIR=$BASE_DIR/ifs

export LD_LIBRARY_PATH=$LD_LIBRARY_PATH:$IFSDIR:/j9/bin:/home:/proc/boot
#############################################################
# Here begins the VW specific part
# Script Version 7.10.10 23.06.17_RELEASE_1
# HMI Variant: STD2Nav_EU
# ############################################################
# JVM memory management parameters
VMOPTIONS="$VMOPTIONS -Xmca256k -Xmco128k -Xmo44m -Xmoi0 -Xmn2048k -Xmx126m"

# JVM use micro JIT
VMOPTIONS="$VMOPTIONS -Xmjit:code=4096,singlecache"

################# Disable this section for SOP Release #####################




# use a diffent threshold for the ASL Dispatcher queue before the DSI events are disabled
VMOPTIONS="$VMOPTIONS -DGenericEvents.queueOverloadThreshold=400"

###################### END ##########################################

# HMI: Base installation paths of the HMI
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.installation.directory=$VWHMIBASE_DIR/"
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.configuration.directory=$MIBCFG/"
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.resources.directory=$VWSKINS/"

# Defines this build as a development version
# VMOPTIONS="$VMOPTIONS -Dde.vw.mib.developmentbuild"

# Setup logging for DSITracer
VMOPTIONS="$VMOPTIONS -DLOG=all=2"
# VMOPTIONS="$VMOPTIONS -Dde.audi.tghu.traceConfig=$BASE_DIR/config/traceConfig.properties"
# VMOPTIONS="$VMOPTIONS -Ddsitracer.client.lib=$BASE_DIR/tracer/DSITracer-clientData.bin"

#############################################################
# Enable the Debug feaures of the HMI 
# if startup order DEBUG is set the HMI Monitor and debug 
# Probs can be used 
# This is switched off by default
#############################################################
# Do not change manually. Used by GEM.
DSITRACER_ACTIVATED=no

# VMOPTIONS="$VMOPTIONS -Dde.vw.mib.startup.flag=DEBUG"


# Set the HMi internal startup order
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.startup.order=TARGET"
VMOPTIONS="$VMOPTIONS -noverify"
VMOPTIONS="$VMOPTIONS -DuseStartupBootExtension"
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.main.thread.prio=7"

# HMI: Tell the HMI where the bundles.properties file is located
# ---- drivemode mod (start) ----
# Loads the start-up drive mode module unless it is switched off or a previous start with it failed.
DM_DIR=/tsd/var/drivemode
DM_BUNDLES=HMI/config/bundles.properties
DM_CP=""
if [ "$SYSTEM_RUNMODE" != "swdl" ] && [ -d $DM_DIR ] && [ -f $MIBJAR/drivemode.jar ] && [ -f $MIBCFG/bundles_drivemode.properties ] && [ ! -f $DM_DIR/off ] && [ ! -f /media/mp000/drivemode_off.txt ] && [ ! -f /media/mp001/drivemode_off.txt ]; then
  if [ -f $DM_DIR/starting ] || [ -f $DM_DIR/sending ]; then
    # the last start with the module did not finish: start clean now, give up for good the second time
    if [ -f $DM_DIR/failed1 ]; then
      echo "two failed starts" > $DM_DIR/off
    else
      echo 1 > $DM_DIR/failed1
    fi
    rm -f $DM_DIR/starting $DM_DIR/sending
  else
    if echo 1 > $DM_DIR/starting; then
      if [ -f $DM_DIR/starting ]; then
        DM_BUNDLES=HMI/config/bundles_drivemode.properties
        DM_CP=":$MIBJAR/drivemode.jar"
      fi
    fi
  fi
fi
# ---- drivemode mod (end) ----
VMOPTIONS="$VMOPTIONS -Dbundles.properties=$DM_BUNDLES"

# HMI: Tell the HMI where the threads.properties file is located
VMOPTIONS="$VMOPTIONS -Dthreads.properties=HMI/config/threads.properties"

# HMI: Tell the HMI where the logging.properties file is located
VMOPTIONS="$VMOPTIONS -Dlogging.properties=HMI/config/logging.properties"

# HMI: Tell the HMI where the system.properties file is located
VMOPTIONS="$VMOPTIONS -Dsystem.properties=HMI/config/system.properties"

# HMI: Tell the HMI where the debugprobe.properties file is located
# VMOPTIONS="$VMOPTIONS -Ddebugprobes.config=HMI/config/debugprobes.config"

# HMI: Tell the HMI-Monitor where to find the other config files
VMOPTIONS="$VMOPTIONS -Ddebugprobes.config.path=HMI/config"

# HMI: Tell the HMI where the dsiexclude.properties is located
VMOPTIONS="$VMOPTIONS -Ddsiexclude.properties=HMI/config/dsiexclude.properties"

# Tell the HMI where the diagApi.properties file is located
# VMOPTIONS="$VMOPTIONS -DdiagApi.properties=HMI/config/diagApi.properties"



# Mountpoint for SD-Cards
VMOPTIONS="$VMOPTIONS -DConfigurationManager.SdRoots=/media/mp000;/media/mp001"

# Generic Event Pooling settings
VMOPTIONS="$VMOPTIONS -DGenericEvents.activatePooling=true"
VMOPTIONS="$VMOPTIONS -DGenericEventPool.poolSize=2048"
VMOPTIONS="$VMOPTIONS -DGenericEventPool.poolPreFill=512"

# Enable JXE-Loader for zipped view handlers
VMOPTIONS="$VMOPTIONS -Dviewhandler.format=zip"


# Path to the widgetfactory resource file (temporary parameter)
VMOPTIONS="$VMOPTIONS -Dvw.mib.resources=HMI/res"

# Define the Timeout for DSI and the domain
VMOPTIONS="$VMOPTIONS -DdsiTimeout=20000 -DdomainTimeout=120000"

# Tell the HMI where the .esd files for GEM are located
VMOPTIONS="$VMOPTIONS -Dde.audi.gem.path.esdfiles=/tsd/etc/persistence/esd"



# Reference to the supplier implemented location factory
VMOPTIONS="$VMOPTIONS -Ddsi.adapter.factory.class=tsd.mibstd2.hmi.dsi.base.NavigationFactory"



# Temporary parameter in order to get the target started (last user mode)
VMOPTIONS="$VMOPTIONS -DSTARTUP_LUM_READY=true"

# Set ABT initial gesture mask
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.asl.internal.util.SystemKeyUtil.abtMaskSetting=255"

# Enable the logging watchdog
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.log4mib.watchdog.enabled=true"

# The time ASL media waits for the last used medium
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.asl.media.startupListTimer=20000"


# Ruleset for all languages
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.format.4asl.rulesets=HMI/config/locationformattingrules_en_US.properties"

# Rulesetdirectory
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.format.4asl.rulesets.directory=HMI/config"



# Setting native logging cofiguration data file
VMOPTIONS="$VMOPTIONS -Dtsd.logging.ini.path=/tsd/etc/system/logging/logging.ini"













# New flag to set the time scale factor for the gesture update 2 method, by default shall be set to 1
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.asl.internal.system.updateGesture2TimeScaleFactor=10"


# Enable the MIB Logging Protocol
VMOPTIONS="$VMOPTIONS  -Dde.vw.mib.log4mib.mlp.enabled=true"

# Enable Personalization. This means to enable the listerener to get the information for the user profile
VMOPTIONS="$VMOPTIONS  -Dde.vw.mib.personalization.useDsiUpdates=true"

# Define the default values used by driverdistraction (NHTSA) if no valid coding is available on the target (coding will overwrite the default value)
VMOPTIONS="$VMOPTIONS  -Dde.vw.mib.driverdistraction.default=ALLOFF"
# VMOPTIONS="$VMOPTIONS  -Dde.vw.mib.driverdistraction.default=ALLON"

# # Define the  values used by driverdistraction (NHTSA) to overwrite the coding for tests
# VMOPTIONS="$VMOPTIONS  -Dde.vw.mib.driverdistraction.overwrite=ALLOFF"
# VMOPTIONS="$VMOPTIONS  -Dde.vw.mib.driverdistraction.overwrite=ALLON"
# VMOPTIONS="$VMOPTIONS  -Dde.vw.mib.driverdistraction.overwrite=<value>"


# # ##################################################################################################################
# RSE specific settings 
# # ##################################################################################################################

# Override SWaP
# VMOPTIONS="$VMOPTIONS -Dde.vw.mib.asl.internal.exlap.overrideSWaP"


# # ##################################################################################################################
# Graphics settings
# # ##################################################################################################################

# HMI: Reduce the drawing frequency for the debug version
# VMOPTIONS="$VMOPTIONS -Dde.vw.mib.animation.frequency=20"
# VMOPTIONS="$VMOPTIONS -Dde.vw.mib.repaint.frequency=20"

# # ##################################################################################################################
# SWDL specific settings 
# # ##################################################################################################################

if [ "$SYSTEM_RUNMODE" == "swdl" ]; then
   echo "---------------------------------------------
   echo "Runmode: SWDL was detected"
   echo "---------------------------------------------
   VMOPTIONS="$VMOPTIONS -Dde.vw.mib.runmode.is_swdl"
else
  VMOPTIONS="$VMOPTIONS -Dde.vw.mib.runmode.is_normal"
fi


# ################################################################################################################## 
# Debugging  specific settings
# ##################################################################################################################
# Enable Linenumbers in case of exceptions, even if no debugging is enabled
# VMOPTIONS="$VMOPTIONS -Xlinenumbers"

# Start J9 Micro Analyzer
# VMOPTIONS="$VMOPTIONS -analyze:ia=192.168.1.2" 

# Set verbosity of the VM
# VMOPTIONS="$VMOPTIONS -verbose:gc"    

# Enables the MB Java Profiler on the target
# VMOPTIONS="$VMOPTIONS -Djava.compiler=NONE -Xrunprof:net=192.168.1.2:5115"

# Enable thread dumps in case of fatal errors
# VMOPTIONS="$VMOPTIONS -DdumpThreadsMs=60000 -DdumpThreadDelayMs=60000

# Enable the heap dump in case of a OOM
VMOPTIONS="$VMOPTIONS -DheapDumpOnOOM=true"

# JVM parameters for remote debugging, must be added on first position
# VMOPTIONS="-Xdebug -Xnoagent -Xrunjdwp:transport=dt_socket,server=y,suspend=n,address=12345 $VMOPTIONS"

# # Set the priority of the logging thread
# # VMOPTIONS="$VMOPTIONS -Dde.vw.mib.log4mib.thread.prio=9"

# # Disable watchdog for Java-debugging
# VMOPTIONS="$VMOPTIONS -Dde.vw.mib.threads.disableWatchdog=true"

VMOPTIONS="$VMOPTIONS -DErrorDumpDir=$BASE_DIR/errlog/"


# Enable the method dsiPowerManagement.rebootSystemCritica for reboot to enable core dumps
VMOPTIONS="$VMOPTIONS -Dde.vw.mib.threads.disableWatchdog=true"



# ---- VM Start -------------------------------------------------------------------

J9LIB=/j9/lib
J9LIBF=/j9/lib/jclFoundation11

J9VM="on -p 20 /j9/bin/j9"
# J9VM="/j9/bin/j9" 

# Sets the bootstrap class path (release version)

BOOTCLASSPATH="$IFSDIR/tsd.mibstd2.hmi.v2.jxe:$IFSDIR/MIBHMI.jxe:$J9LIB/charconv.zip:$J9LIBF/locale.zip:$MIBJAR/GEM.jar:$J9LIBF/ext/j9jce.jar:$MIBLIB/bcprov-jdk14.jar$DM_CP"
# BOOTCLASSPATH="$BASE_DIR/tsd.mibstd2.hmi.v2.jxe:$BASE_DIR/HMI/jxe/MIBHMI-STD-H29.319.120.jxe:$J9LIB/charconv.zip:$J9LIBF/locale.zip:$MIBJAR/GEM.jar:$J9LIBF/ext/j9jce.jar:$MIBLIB/bcprov-jdk14.jar"




JAVA_LIBRARY_PATH="$IFSDIR:/j9/bin:."

#TSD internal 
#PARAMETERS="$PARAMETERS -Xdbg:server=y"

#TSD internal 
PARAMETERS="$PARAMETERS -DTSD_LogLevel=WARN"

#TSD internal 
PARAMETERS="$PARAMETERS -Ddebugspi.log.path=/media/mp000/debugspi.log"

# sets the port to triggers the java thread dump. 
PARAMETERS="$PARAMETERS -DdumpThreadOnPort=5421"

PARAMETERS="$PARAMETERS -jcl:foun11"
PARAMETERS="$PARAMETERS -Dcom.ibm.oti.vm.bootstrap.library.path=$JAVA_LIBRARY_PATH"
PARAMETERS="$PARAMETERS -Xbootclasspath:$BOOTCLASSPATH"
PARAMETERS="$PARAMETERS -Djava.library.path=$JAVA_LIBRARY_PATH"



echo "---call ------------------------------------------------"
$J9VM  $VMOPTIONS $PARAMETERS de.vw.mib.MIBMain
echo "---call ------------------------------------------------"
