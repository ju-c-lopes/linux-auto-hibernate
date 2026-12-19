#!/bin/bash

# Replace <the-folder-for-credentials> for your desired folder
credhome="$HOME/<the-folder-for-credentials>/credentials-home"
# credplaceholder="$HOME/<the-folder-for-credentials>/credentials-placeholder"


authenticate() {
    local credentials_file="$1"
    local -a AUTH
    local response
    local token

    if [[ ! -r "$credentials_file" ]]; then
        echo "Credentials file unavailable: $credentials_file" >&2
        return 2
    fi

    # -t flag don't catch \n character
    mapfile -t AUTH < "$credentials_file"

    if [[ "${#AUTH[@]}" -lt 3 ]]; then
        echo "Incomplete credentials file." >&2
        return 2
    fi

    response=$(curl -fsS -X 'POST' \
        "${AUTH[0]}/Users/AuthenticateByName" \
        -H 'accept: application/json' \
        -H 'Content-Type: application/json' \
        -H 'Authorization: MediaBrowser Client="AutoHibernate", Device="Homelab", DeviceId="auto-hibernate", Version="1.0"' \
        -d "$(jq -n \
            --arg username "${AUTH[1]}" \
            --arg password "${AUTH[2]}" \
            '{Username: $username, Pw: $password}')") || {
                echo "Failed authentication: $credentials_file" >&2
                return 2
            }
    
    token=$(jq -er '.AccessToken | strings | select(length > 0)' <<< "$response") || {
        echo "Token not found in the API response." >&2
        return 1
    }

    printf '%s' "$token"
}

unset AUTH_HOME # AUTH_PLACEHOLDER

TOKEN_HOME=$(authenticate "$credhome") || exit $?
#TOKEN_PLACEHOLDER=$(authenticate "$credplaceholder") || exit $?

printf '%s\n%s\n' "$TOKEN_HOME" "$TOKEN_PLACEHOLDER"
