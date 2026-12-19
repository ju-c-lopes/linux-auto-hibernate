#!/bin/bash

FLAG="/tmp/hibernate-resume"

# Fist execution after resume
if [ -f "$FLAG" ]; then
    # Uncomment the line below for X11 graphic server
    #xdotool mousemove_relative -- 1 1

    # For Wayland
    # Adapted with dotool
    # Reference: https://github.com/nick-tgcs/dotool
    echo "mousemove 1 1" | dotool
    rm "$FLAG"
    logger -t auto-hibernate "Return from hibernation at $(date)"
    exit 0
fi

# Only allow hibernation after defined time
# In the example, afer 22:00 or 10:00 PM

# Uncomment below if you want to run it after a defined time
# ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓

#HOUR=$(date +%H)
#if [ "$HOUR" -lt 22 ]; then
#    exit 0
#fi
# ↑ ↑ ↑ ↑  Until here ↑ ↑ ↑ ↑ ↑ ↑

# Uncomment the line below for X11 display server
#IDLE=$(xprintidle)

# Idletime: Tool saved in /usr/local/bin with u+x mode permission
# a copy of it is present in ./tools/idletime
# This version was made for Wayland display server
IDLE=$(idletime)

IDLE_MIN=$(( IDLE / 1000 / 60 ))

logger -t auto-hibernate "Idle time: $IDLE ms or $IDLE_MIN min, checked now"


MEDIA=$(playerctl status 2>/dev/null)
logger -t auto-hibernate "Media control: $MEDIA"

# Don't hibernate if playing
if [ "$MEDIA" = "Playing" ]; then
    logger -t auto-hibernate "Playing media, idle: $IDLE ms or $IDLE_MIN minutes, no hibernate"
    exit 0
fi

# If Samba operetion is happening, don't hibernate
has_samba_clients() {
    sudo smbstatus --shares | grep -E '^[a-zA-Z0-9_-]+\s+[0-9]+' >/dev/null
}

if has_samba_clients; then
    logger -t auto-hibernate "Samba client connected, idle: $IDLE ms or $IDLE_MIN minutes, no hibernate"
    exit 0
else
    logger -t auto-hibernate "No Samba clients"
fi

# If SSH connection is established, don't hibernate
has_ssh_connections() {
    ss -tna 'sport = :22' | grep -q 'ESTAB'
}

if has_ssh_connections; then
    logger -t auto-hibernate "SSH connected, idle: $IDLE ms or $IDLE_MIN minutes, no hibernate"
    exit 0
else
    logger -t auto-hibernate "No SSH connections"
fi

# If there are any guacamole session open, don't hibernate
# Replace "<service-folder>" for your service folder
~/<service-folder>/guac-check.sh
status=$?

if [[ "$status" -ne 1 ]]; then
    exit 0
fi

# If any Jellyfin instance is playing, don't hibernate
# Replace "<service-folder>" for your service folder
~/<service-folder>/jelly-check.sh
JELLY_STATUS=$?

if [[ "$JELLY_STATUS" -eq 0 ]]; then
    logger -t auto-hibernate "Active Jellyfin playback. Hibernate prevented."
    exit 0
elif [[ "$JELLY_STATUS" -ne 1 ]]; then
    logger -t auto-hibernate "Jellyfin check failed. Hibernate prevented."
    exit 0
fi

# 15 minutes = 900000 ms
# The time can be set to increase or decrease here
LIMIT=900000
logger -t auto-hibernate "Idle vs limit: $IDLE vs $LIMIT"

if [ "$IDLE" -ge "$LIMIT" ]; then
    logger -t auto-hibernate "Locking the screen, hibernating..."
    loginctl lock-session
    sleep 2

    # schedule the return after resume
    touch "$FLAG"

    sudo systemctl hibernate
fi
