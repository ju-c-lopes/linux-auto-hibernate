#!/bin/bash

IDLE=$(xprintidle)

IDLE_MIN=$(( IDLE / 1000 / 60 ))

FLAG="/tmp/hibernate-resume"

# Fist execution after resume
if [ -f "$FLAG" ]; then
    xdotool mousemove_relative -- 1 1
    rm "$FLAG"
    exit 0
fi

MEDIA=$(playerctl status 2>/dev/null)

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
fi

# If SSH connection is established, don't hibernate
has_ssh_connections() {
    ss -tna 'sport = :22' | grep -q 'ESTAB'
}

if has_ssh_connections; then
    logger -t auto-hibernate "SSH connected, idle: $IDLE ms or $IDLE_MIN minutes, no hibernate"
    exit 0
fi

# 30 minutes = 1800000 ms
# The time can be set to increase or decrease here
LIMIT=1800000

if [ "$IDLE" -ge "$LIMIT" ]; then
    logger -t auto-hibernate "Locking the screen, hibernating..."
    loginctl lock-session
    sleep 2

    # schedule the return after resume
    touch "$FLAG"

    sudo systemctl hibernate
fi
