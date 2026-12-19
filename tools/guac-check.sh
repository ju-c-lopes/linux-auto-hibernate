#!/bin/bash

has_guacamole_sessions() {
    local credentials auth token datasource active_sessions
    local -a GUAC_CREDENTIALS

    # Replace <the-folder-for-credentials> for your desired folder
    credentials="$HOME/<the-folder-for-credentials>/credentials"

    if [[ ! -r "$credentials" ]]; then
        logger -t auto-hibernate "Guacamole credentials unavailable. Hibernate prevented."
        return 2
    fi

    mapfile -t GUAC_CREDENTIALS < "$credentials"

    if [[ ${#GUAC_CREDENTIALS[@]} -lt 2 ]]; then
        logger -t auto-hibernate "Invalid Guacamole credentials. Hibernate prevented."
        return 2
    fi

    # Replace '<the-url-for-guacamole>' for the real URL
    auth=$(curl -fsS --max-time 10 -X POST \
        --data-urlencode "username=${GUAC_CREDENTIALS[0]}" \
        --data-urlencode "password=${GUAC_CREDENTIALS[1]}" \
        '<the-url-for-guacamole>'/api/tokens)

    unset GUAC_CREDENTIALS

    if [[ $? -ne 0 || -z "$auth" ]]; then
        logger -t auto-hibernate "Guacamole authentication failed. Hibernate prevented."
        return 2
    fi

    token=$(jq -r '.authToken // empty' <<< "$auth")
    datasource=$(jq -r '.dataSource // empty' <<< "$auth")
    unset auth

    if [[ -z "$token" || -z "$datasource" ]]; then
        logger -t auto-hibernate "Invalid Guacamole authentication response. Hibernate prevented."
        return 2
    fi

    # Replace <the-url-for-guacamole> for the real URL
    active_sessions=$(curl -fsS --max-time 10 \
        "<the-url-for-guacamole>/guacamole/api/session/data/$datasource/activeConnections?token=$token")

    unset token datasource

    if [[ $? -ne 0 || -z "$active_sessions" ]]; then
        logger -t auto-hibernate "Guacamole session query failed. Hibernate prevented."
        return 2
    fi

    if ! jq -e 'type == "object"' <<< "$active_sessions" >/dev/null; then
        logger -t auto-hibernate "Invalid Guacamole session response. Hibernate prevented."
        return 2
    fi

    if [[ $(jq 'length' <<< "$active_sessions") -gt 0 ]]; then
        logger -t auto-hibernate "Active Guacamole sessions detected. Hibernate prevented."
        return 0
    fi

    logger -t auto-hibernate "No active Guacamole sessions."
    return 1
}

has_guacamole_sessions
exit $?
