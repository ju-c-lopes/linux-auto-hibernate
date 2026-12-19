# New Context & More Watchers

The first version of `linux-auto-hibernate` was really useful, but some happenings changed the way that my devices should work, so the automation had to be frozen.

| Table of Contents | 
| -- |
| ▶ [My Homelab](#my-homelab) |
| ▶ [Wayland as the display server](#wayland-as-the-display-server) |
| &emsp;▷ [Switching <i>xprintidle</i> for <i>idletime</i>](#switching-xprintidle-for-idletime) |
| &emsp;▷ [Switching <i>xdotool</i> for <i>>dotool</i>](#switching-xdotool-for-dotool) |
| ▶ [New services in the Homelab, new watchers](#new-services-in-the-homelab-new-watchers) |
| &emsp;▷ [Apache Guacamole](#apache-guacamole) |
| &emsp;▷ [Jellyfin](#jellyfin) |
| ▶ [Final Adjustments](#final-adjustments) |
| &emsp;▷ [Run after defined time of the day](#run-after-defined-time-of-the-day) |
| &emsp;▷ [Turn on in the morning](#turn-on-in-the-morning) |
| &emsp;▷ [Lock Screen in Wayland](#lock-screen-in-wayland) |
| ▶ [Conclusion](#conclusion) |

## My Homelab

The PC which `linux-auto-hibernate` was created for had needed to provide my [personal blog](https://techxperience.blog/) because I couldn`t afford a cloud plataform or a VPS to host it, then the computer were working through each day and set off at the end of night.

So then I was able to get a computer that use less energy, providing my personal blog 24/7 and turned the older one off.

In the meantime, the homelab was growing. Now, it has the following services:
* <u>Nextcloud</u> *(An open source cloud platform)*
* <u>Jellyfin</u> *(An open source media server)*
* <u>Apache Guacamole</u> *(An open source remote client/server)*

But, suddenly, the energy bill increase bigger, not just cause the new PC, it had worked several months after I get it, but the summer came to us and the bill taxes came together, we need to decrease our bill, then I brought `linux-auto-hibernate` back.

## Wayland as the display server

This new one computer is working with Wayland display server, the opposite of the older one, then many functionalities wouldn`t work, and I needed to find replacements.

### Switching `xprintidle` for `idletime`

The `xprintidle` tool worked wonderfully well, it measured perfectly the idle time of the machine, but it was created to work with _**`X11 display server`**_, then I needed to find another solution to measure the idle time in *Wayland*.

It was where I got to know about `Mutter`, a *window manager* for Gnome who works with Wayland, then I found some ways that it handle with idle monitor.

Mutter have an interface called `org.gnome.Mutter.IdleMonitor` that provides us one funcionality to monitor the idle time, called `GetIdletime`. Through D-Bus, it can check the idle time, where we can run with:

```bash
gdbus call --session \
    --dest org.gnome.Mutter.IdleMonitor \
    --object-path /org/gnome/Mutter/IdleMonitor/Core \
    --method org.gnome.Mutter.IdleMonitor.GetIdletime | grep -oP 'uint64 \K\d+'

# the return without grep is (uint64 XX,) where X is a number in milliseconds
```

The command with grep return the number in milliseconds, as well as `xprintidle`, then I saved the command in a shell script file called **`idletime`** and place it in `auto-hibernate.sh` file switching *xprintidle*.

### Switching `xdotool` for `dotool`

The tool `xdotool` is used in *X11 display server* to simulate an action as mouse interaction or pressed keyboard key to prevent the return from hibernation last too short.

An alternative to work in Wayland is `dotool`, a tool developed by **`John Gebbie`** accessible through his GitHub repo at <u>*[https://github.com/nick-tgcs/dotool](https://github.com/nick-tgcs/dotool)*</u>.

This tool can work both X11 and Wayland display servers, it uses the `uinput` of the Linux kernel by reading stdin instructions, then I set it as following below:

```bash
echo "mousemove 1 1" | dotool
```

## New services in the Homelab, new watchers

The new services that were added to my Homelab has become between the most used services.

1. **Apache Guacamole**:<br>
&emsp;This open source service replaced Anydesk in my Homelab, allowing me to get remote access from any to any device into my network (and also from outside). Through a browser, I can open the `web-application` client and access my devices remotely.
<br>

2. **Jellyfin**:<br>
&emsp;This service has become my standard multimedia entertainment, and not just one, but two instances were defined at home, one with my private library and other to provide a library to my parents.

### Apache Guacamole

Being an often accessible tool, available for other devices, I needed to prevent `auto-hibernate` to trigger when the tool is used.

To watch its activity I needed to access my user and get a token to be able to do a request to the API, and get its response if a user has any session open.

For that, I created a credential file, setting its permission to `400`, allowing only my user read it, if I'll need to update it, I set it temporarily to `600`, returning to `400` after this.

With the credential file, I was able to create the `has_guacamole_sessions` function that make two request to the `Apache Guacamole API` using the two endpoints:

```bash
# This endpoint is accessed to get both the token 
# authorization and the datasource where credentials
# is stored, information needed to make the second request
/api/tokens

# The second endpoint returns all active sessions
/api/session/data/$datasource/activeConnections?token=$token
```

The file `guac-check.sh` might return two types of responses:

* *<u>Return</u> `0`*:<br>
&emsp;Checks if there are any active session, which will prevent `auto-hibernate` run.
<br>

* *<u>Return</u> `2`*:<br>
&emsp;A fail-safe verification, for both authentication and query fails errors.
<br>

* *<u>Return</u> `1`*:<br>
&emsp; `auto-hibernate` will run only if this return happens, making sure that there are no active session

### Jellyfin

To verify the Jellyfin instances, I discover that each instance deliver a `swagger` documentation at **`/api-docs/swagger/index.html`**. Then, I was going to study its endpoints.

Just like `Apache Guacamole` I needed to get the token to be able to check any active session for Jellyfin, therefore I also created another credential file to Jellyfin.

Now I can use the following endpoints:

```bash
# The needed endpoint to catch the token
/Users/AuthenticateByName

# The enpoint to check active sessions
/Sessions
```

To get the token, it was needed to identify the response for the first endpoint, to do that I use the `jq` command-line in the parameter `-d` of `curl` to extract its field and return its value. The complete command ended up like below:

```bash
# The credential file I configured with:
# URL for the first line -> AUTH[0]
# Username for the second line -> AUTH[1]
# Password for the third line -> AUTH[2]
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
```

Then I can recover the token or return a failed response.

Now I am able to make se second request to `Jellyfin API` and, using the `jq` command line again, I can verify if there are any active session.

```bash
# If anyone is just logged, we make "auto-hibernate" run
# IF there are any media playing, "auto-hibernate" doesn`t run
if jq -e '
        any(.[];
            .NowPlayingItem != null and
            .PlayState.IsPaused == false
        )
    ' <<< "$response" > /dev/null; then
        logger -t auto-hibernate "Active Jellyfin playback detected: $url"
        return 0
```

The same **`return`** response defined for `Apache Guacamole` is being defined for **Jellyfin**.

If the last `return` of `check_instance` function is reached, in this case, with `code 1`, the script `auto-hibernate` is allowed to run.

## Final Adjustments

### Run after defined time of the day

Because the PC is hosting my `personal blog`, the PC needs to be on during the day, when accesses to the website might happen, then I defined to `auto-hibernate` script run after 22 hours or 10 PM.

The instructions to allow only run after this time, the script checks if the hour is less than 22, if it`s **true**, the script doesn't continue, otherwise it runs. The instructions for this ended up like below:

```bash
# Only allow hibernation after 22:00
HOUR=$(date +%H)

if [ "$HOUR" -lt 22 ]; then
    exit 0
fi
```
With this, the PC can stay in hibernation throughout the night until turns on in the morning again.

### Turn on in the morning

As I was exploring the PC BIOS, I found the functionality to wake up the machine at a defined time. The machine needs to be plugged to this functionality works.

Then, first I defined to 07:00 AM to trigger the machine on, but the clock of the BIOS doesn't keep the time saved, reseting after a restart. The clock of the BIOS is defined as UTC, while our timezone is GMT -03.

The first time, the machine woke up at 04:00 AM, then I needed to adjust the trigger to run 10:00 UTC in the BIOS, to be triggered 07:00 GMT -03 in our timezone.

The next triggers run as expected.

### Lock Screen in Wayland

Finally, there was the difficulty to allow remote access during the screen is locked. It is a security restriction present in Wayland.

But as I am running in my homelab, it's ok my lock screen has permission for remote access.

Therefore I found the GNOME extension called **`Allow Locked Remote Desktop`**, developed by **`Jonathan Kamens`** at his GitHub repo [<u>`https://github.com/jikamens/allow-locked-remote-desktop/`</u>](https://github.com/jikamens/allow-locked-remote-desktop/).

By installing this extension and activating it asap, now I can reach the lock screen through remote access like `Apache Guacamole`.

## Conclusion

What a great breakthrough `linux-auto-hibernate` reached. Covering more cases, running in defined hours of the day, everything to try save a bit of our energy bill.

I hope we'll be able to reach this goal for our next bills.

But I also mention that cases as virtual machines weren't covered yet, but these case are not forgotten.

Soon I'll hope to return with news. Thanks!