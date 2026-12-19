#!/bin/bash

# This service check works along with jelly-auth.sh service
# They can work with one or more Jellyfin instances
# If you have more instances, you can uncomment "credplaceholder" line an its respective references
# You can replicate them for more instances

# Replace <the-folder-for-credentials> for your desired folder
credhome="$HOME/<the-folder-for-credentials>/credentials-home"
#credplaceholder="$HOME/<the-folder-for-credentials>/credentials-placeholder"

# -t flag don't catch \n character
mapfile -t AUTH_HOME < "$credhome"
#mapfile -t AUTH_PLACEHOLDER < "$credplaceholder"

URL_HOME="${AUTH_HOME[0]}"
#URL_PLACEHOLDER="${AUTH_PLACEHOLDER[0]}"

unset AUTH_HOME # AUTH_PLACEHOLDER

# Replace "<service-folder>" for your service folder
TOKENS=$(~/<service-folder>/jelly-auth.sh) || {
    logger -t auto-hibernate "Jellyfin authentication failed."
    exit 2
}

mapfile -t TOKENS <<< "$TOKENS"

# Uncomment if section for more than one instance
# ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓
# if [[ "${#TOKENS[@]}" -ne 2 ]]; then
#     logger -t auto-hibernate "Invalid number of Jellyfin tokens."
#     exit 2
# fi

TOKEN_HOME="${TOKENS[0]}"
# TOKEN_PLACEHOLDER="${TOKENS[1]}"

unset TOKENS

check_instance() {
    local url="$1"
    local token="$2"
    local response

    response=$(curl -fsS \
        -H "Accept: application/json" \
        -H "Authorization: MediaBrowser Client=\"AutoHibernate\", Device=\"Homelab\", DeviceId=\"auto-hibernate\", Version=\"1.0\", Token=\"$token\"" \
        "$url/Sessions") || {
            logger -t auto-hibernate "Jellyfin authentication request failed: $url"
            return 2
        }

    if ! jq -e 'type == "array"' <<< "$response" > /dev/null; then
        logger -t auto-hibernate "Invalid Jellyfin API response: $url"
        return 2
    fi

    if jq -e '
        any(.[];
            .NowPlayingItem != null and
            .PlayState.IsPaused == false
        )
    ' <<< "$response" > /dev/null; then
        logger -t auto-hibernate "Active Jellyfin playback detected: $url"
        return 0
    else
        status=$?

        if [[ "$status" -ne 1 ]]; then
            logger -t auto-hibernate "Failed to process Jellyfin sessions: $url"
            return 2
        fi
    fi

    return 1
}

check_jellyfin() {
    check_instance "$URL_HOME" "$TOKEN_HOME"
    status=$?

    if [[ "$status" -ne 1 ]]; then
        return "$status"
    fi

    # For more than one instance, uncomment lines below
    # ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓

    # check_instance "$URL_PLACEHOLDER" "$TOKEN_PLACEHOLDER"
    # status=$?

    # if [[ "$status" -ne 1 ]]; then
    #     return "$status"
    # fi

    logger -t auto-hibernate "No active Jellyfin playback detected on any Jellyfin instance."
    return 1
}

check_jellyfin
