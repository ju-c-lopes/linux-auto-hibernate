# 🔋 Energy Saving | Linux Auto Hibernate

_Linux Auto-Hibernation to keep the current session and save energy._

**Purpose**: It’s common to leave our devices such as computers and plugged laptops on to save our work context, aiming to return as soon as possible. However, idle time can increase a lot, spending too much energy, and this practice costs a lot.

Thinking to save energy, and money, automate idle time to hibernate those devices, could be a reasonable solution for savings and keep our context working ready.

| Table of Contents | 
| -- |
| ▶ [Why Hibernation?](#why-hibernation-%E2%80%8D%EF%B8%8F) |
| ▶ [What was needed to Hibernate work?](#what-was-needed-to-hibernate-work-%EF%B8%8F) |
| &emsp;▷ [Swap partition](#swap-partition-) |
| &emsp;▷ [Measure the idle time](#measure-the-idle-time-️) |
| &emsp;▷ [Script as a service](#script-as-a-service-️) |
| &emsp;▷ [Refer swap inside grub file](#refer-swap-inside-grub-file-) |
| &emsp;▷ [Why timer instead service?](#why-timer-instead-service-️) |
| ▶ [Faced Challenges](#faced-challenges-) |
| &emsp;▷ [Wayland and Hibernation Issues](#wayland-and-hibernation-issues-️) |
| &emsp;▷ [Unauthourized Access When Away](#unauthourized-access-when-away-) |
| &emsp;▷ [Short Time to Log In after resume](#short-time-to-log-in-after-resume-️) |
| &emsp;▷ [What The Solution Wasn't Covering so far](#what-the-solution-wasnt-covering-so-far) |
| &emsp;&emsp;⟞ [Long multimedia in the Browser](#long-multimedia-in-the-browser-) |
| &emsp;&emsp;⟞ [Managing files through local network with Samba](#managing-files-through-local-network-with-samba-) |
| &emsp;&emsp;⟞ [SSH activity](#ssh-activity-) |
| &emsp;▷  [The Most Challenging Case](#the-most-challenging-case-️) |
| ▶ [Conclusion](#conclusion-) |

> **OBS:** There are new updates that can be read at [Update.md file](./UPDATE.md)

## Why Hibernation? 🐻‍❄️
* **Power Off**: By turning off our devices, it’s cost nothing of energy, but, when returning, we need to open all our work environment til it’s ready.
* **Sleep mode**: It would save some energy, but keeps devices on, because all state is saved in a volatile storage (RAM), if energy falls, all work is gone.
* **Hibernation**: Energy is completely off, the state is kept in a non-volatile storage (HDD/SSD), in the swap partition into the system. If energy falls, we don’t need to worry about work lost.

## What was needed to Hibernate work? ⚙️
As said previously, this functionality works in non-volatile storage, such as HDDs and SSDs through a swap partition.

### Swap partition 💾
It works as a “virtual memory” or a “disk-backed memory” to handle with large RAM usage or also to optimize less frequent used memory blocks, freeing RAM to handle with current work.

Its role in hibernation is to take a snapshot of the current system status and save it to be recovered later, in other words, it’ll catch everything that are being processed in the RAM memory and save everything into HDD/SSD.

For a reliable hibernation, the swap memory, as it’s known, should be large enough to store the memory content, for instance a 8GB RAM, the swap partition may need 8 or larger GB size, as it is used in many cases, even just a piece of this size is filled.

### Measure the idle time ⏱️
When we get far from our devices, we need to identify the time we’re out. To measure it, there is a tool called `xprintidle`. It will get if no action is taken, as a mouse movement or the keyboard keys pressed.

I installed it in my distro Debian as follows:

```bash
# -y used to avoid confirmation
sudo apt install xprintidle -y
```

Executing it will return the idle time in milliseconds.

In the script, I checked the time over 30 minutes, the same as 1800000 milliseconds, then when the time is over 30 minutes, hibernation is triggered.

> **Update:** Idletime now have an alternative for Wayland, read here ⇾ [Switching <i>xprintidle</i> for <i>idletime</i>](./UPDATE.md#switching-xprintidle-for-idletime)

### Script as a service 🛠️
The script needs to run as a service to keep reading the idle time running as a timer. To do that, it was needed to create the service, as following:

```bash
mkdir -p ~/.config/systemd/user
nano ~/.config/systemd/user/auto-hibernate.service
```

Then, I inserted the content below:

```bash
[Unit]
Description=Auto Hibernate Check

[Service]
Type=oneshot
ExecStart=%h/.local/bin/auto-hibernate.sh
```

It’s a single run that works along with the timer, defined by the file:

```bash
nano ~/.config/systemd/user/auto-hibernate.timer
```

With the following content:

```bash
[Unit]
Description=Run auto-hibernate check every minute

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min

[Install]
WantedBy=timers.target
```

This set of tools will run minute by minute measuring the idle time, but we need to activate them, as following:

```bash
systemctl --user daemon-reload
systemctl --user enable --now auto-hibernate.timer
```

Maybe root access is needed to run, if it’s the case, just run with `sudo`, removing the `--user` from the previous command.

### Refer swap inside grub file 📜
For the system resume from hibernation, the swap partition must be pointed into the grub file, to get it done, we need open:

```bash
sudo nano /etc/default/grub
```

Then we need to add the following instruction:

```bash
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash resume=UUID=THE_SWAP_UUID"
```

If we don’t know the UUID swap identifier, we can execute the following command to get it:

```bash
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT,UUID,FSUSED,FSAVAIL,FSUSE%
```

This command will return some information about mounted partitions, which will include UUID, we just copy the UUID related to swap partition and add in the grub instruction.

After save grub file, it’s needed to upgrade grub configuration, by executing this command:

```bash
sudo update-grub
sudo update-initramfs -u
sudo reboot
```

With the system rebooted, we can test if everything is working properly, running:

```bash
# if root is needed, just add sudo to the beginning of the instruction
systemctl hibernate
```

After these processes, it was needed to enable this workflow, to do that, I ran:

```bash
systemctl --user enable --now auto-hibernate.timer
```

I ran this instruction to the user level, but I could run it by system level, like this:

```bash
sudo systemctl enable --now auto-hibernate.timer
```

### Why timer instead service? ⏲️
The service will run the script once, then it will not run anymore, because it was defined as “oneshot”.

Running as a timer, it will run the service defined by the script each time, in my case, I set to run minute by minute.

To verify the status process, we can run:

```bash
# Validate the timer whether is active and triggering the service as expected
systemctl --user list-timers
```

It will return the time the service will run again, if there are other active timers, they also would appear here.

---
## Faced Challenges 🧩

### Wayland and Hibernation Issues ⚠️
Although Wayland has been the breakthrough of the display server, it still don't work well along hibernation.

> **Update:** Now it's also working with Wayland, see the update ⇾ [Wayland as the display server](./UPDATE.md#wayland-as-the-display-server)

By resuming from hibernation, the system was stuck with a black screen, which I needed to force turn off, then turn on again.

That occurrence happened in the lock screen that was defined as Wayland, while the rest of the system is working with X11 interface.

> **Note**: This issue was observed on my Debian environment using GDM. The behavior may vary depending on the distribution, desktop environment, and display manager.

The solution for this occurrence is to turn `Wayland=false` at the GDM configuration file:

```bash
sudo nano /etc/gdm3/daemon.conf
```

After restart the system, this configuration forces the system to work just X11 display, including lock and login screen. Although it's older than Wayland, it is stable.

Running the test to hibernate again, the behavior worked well.

### Unauthourized Access When Away 🔒

When the hibernation happens, the snapshot catch the exactly moment of the system, which is unblocked.

By returning, it will deliver this exactly unblocked moment. Thinking I'm away for a long time, other person could arrive and turn on the device, this person will find the device totally open, allowing they to do whatever they want.

To protect the system, I should to block it before hibernation is triggered, then I set it to the script:

```bash
IDLE=$(xprintidle)

if [ "$IDLE" -gt 1800000 ]; then
    # The instruction will block the system before hibernation is triggered
    loginctl lock-session
    sleep 2

    sudo systemctl hibernate
fi
```

Now the snapshot of the system will be blocked, disallowing unauthorized access to the device.

### Short Time to Log In after resume ⏱️

I had reached at a great point	 which I could celebrate 🎉: _**Hibernation worked**_

I was so happy, but then, soon hibernation worked again, I can't get able time to log in the system, then I needed to pay attention to log in immediately to understand what had happened.

And that was the conclusion:

When the system had resumed from hibernation, soon the timer was triggered again, and none action from mouse or keyboard was happened.

The idle time continues to grow, it was spent 30 minutes when the snapshot of the system was taken to resume processes, so then, it continued counting to 31 rapidly. The hibernation must to happen, that was scheduled.

Thinking to solve this, I needed to simulate any action to restart `xprintidle` counter, as a mouse movement or a key pressed, and in this process, I knew the tool called `xdotool` that I installed with the instruction:

```bash
sudo apt install xdotool -y
```

> **Update:** A similar tool to work with Wayland, see here ⇾ [Switching <i>xdotool</i> for <i>dotool</i>](./UPDATE.md#switching-xdotool-for-dotool)

To do this tool work, I needed to simulate any action as soon as the hibernation has resumed, and it needed to be scheduled when hibernation was about to happen.

The solution was to create a *temp file* as a flag, and after the resume, check if this flag was present during the first triggered timer after the resume. So I added the following instruction at the beginning of the script, before `xprintidle` happens:

```bash
FLAG="/tmp/hibernate-resume"

# Fist execution after resume
if [ -f "$FLAG" ]; then
    xdotool mousemove_relative -- 1 1
    rm "$FLAG"
    exit 0
fi
```

This check will simulate the mouse movement if the flag was found, delete it to do not check next triggers and stop the script to `xprintidle` do not work.

And to schedule the flag to be read after the resume, I defined its creation as the idle time was reached to trigger hibernation, after the first check:

```bash
IDLE=$(xprintidle)

if [ "$IDLE" -gt 1800000 ]; then
    loginctl lock-session
    sleep 2

    # set the flag to identify resume
    touch "$FLAG"
    sudo systemctl hibernate
fi
```

When the system is resumed from hibernation, even I am away from the device when the timer happens, the idle time had been reset, and the system will last enough time to hibernate again.

### What The Solution Wasn't Covering so far

The solution already was great, working as planned, it was a wonderful achievement.

I could stop here, but many thoughts came to me:
- "Wait, maybe I'll be consuming some media through my local network, the script won't detect any activity from me."
- "Maybe I'll be connected by ssh, smb or any other way, the script also won't detect it."
- "Maybe I'll be accessing a Virtual Machine which the host is just the gate, I need to cover these cases."

#### Long multimedia in the Browser 🎬

If I'm watching a movie on the browser, it could last over the time the scheduled hibernation trigger, possibly any action from mouse or keyboard won’t 
happen during this time, and the movie will be interrupted by the script.

With that in mind, I learned about MPRIS, which is an interface of the system to identify multimedia status informed by players in general and the majority of browsers.

To get the MPRIS multimedia status from the browser, I also knew the `playerctl`, an application which returns those status, then I installed it running:

```bash
sudo apt install playerctl -y
```

After install this application, I opened a YouTube video on my browser and tested by running:

```bash
playerctl status

# Playing
```

Then I closed the window and ran again:

```bash
playerctl status

# No players found
```

I thought: *"I can use those status to identify running multimedia"*, then I added it to the script, always before the part that trigger the hibernate:

```bash
MEDIA=$(playerctl status 2>/dev/null)

# Don't hibernate if playing
if [ "$MEDIA" = "Playing" ]; then
    echo "Playing a multimedia, don't hibernate"
    exit 0
fi
```

I leave playing a long video over than the time set in the trigger to test it, and as the result, the trigger wasn't hibernate.

One more point to our score 💪🏾

#### Managing files through local network with Samba 📂

All my devices are linked through my network with Samba or smb protocol, frequently I manage files between them.

If an operation is happening at the trigger moment, it would be interrupted by hibernation.

I also have some medias stored that I consume using VLC player in other device using Samba access, then i thought: “If I monitor Samba connection, I can cover both cases.”

By running `sudo smbstatus --help` I could test the command options, then I tested:

```bash
sudo smbstatus --shares
```

This command returned the log below:

```
Service      pid     Machine       Connected at                     Encryption   Signing     
---------------------------------------------------------------------------------------------
share1      79350   192.xxx.xxx.xxx   qui jun  4 09:26:08 2026 -03     -            -           
share2      79350   192.xxx.xxx.xxx   qui jun  4 09:27:40 2026 -03     -            -           
share3      79350   192.xxx.xxx.xxx   qui jun  4 09:24:45 2026 -03     -            -
```

Then I could get just if there are any connection, so I returned the previous instruction to the next exit, using pipe `|` along grep command with 	`-E` flag, that allows me to set an *Extended Regular Expression*, then i set the command below:

```bash
sudo smbstatus --shares | grep -E '^[a-zA-Z0-9_-]+\s+[0-9]+'

# share         79350   192.xxx.xxx.xxx   qui jun  4 09:26:08 2026 -03     -            -
```

This extension will match lines that contain a PID, pointing that there is an active connection, hiding all headings, and it is enough to create the following function to be used into the conditional to avoid hibernation:

```bash
# If Samba operetion is happening, don't hibernate
has_samba_clients() {
    sudo smbstatus --shares | grep -E '^[a-zA-Z0-9_-]+\s+[0-9]+' >/dev/null
}

if has_samba_clients; then
    echo "Samba client connected, don't hibernate"
    exit 0
fi
```

This approach cover both Samba operation files and VLC media playing through `smb://192.xxx.xxx.xxx/media` in other devices.

#### SSH activity 💻

Other common use case of mine is connect terminal through `SSH`, or coding some project using `vscode` along SSH connection which is in other device.

The `ss` command, a socket statistics tool from linux, could allow me to check SSH connection, since SSH uses TCP protocol from transport layer network.

Then the following command would inform me if there are any SSH established connection:

```bash
# -t to TCP protocol
# -n to not resolve names from connection
# -a to report all status, as: LISTEN, ESTAB
ss -tna 'sport = :22' | grep 'ESTAB'

# ESTAB  0      0       192.xxx.xxx.xxx:22    192.xxx.xxx.xxx:49xxx
```

As was done with Samba, it was created a function that return the result quietly with the flag `-q`:

```bash
# If SSH connection is established, don't hibernate
has_ssh_connections() {
    ss -tna 'sport = :22' | grep -q 'ESTAB'
}

if has_ssh_connections; then
    echo "SSH connected, don't hibernate"
    exit 0
fi
```

One more case has been solved 💪🏾

---

### The Most Challenging Case 🖥️

To cover Virtual Machines, I'd need to embrace both `VirtualBox` and `QEMU` that I use with `libvirt` and `virt-manager`.

I sketched some commands about how could I verify VMs activities, but it was more challenging than i thought, then, I've decided to take a break at this point.

Many achievements had been conquered:
* Hibernate is working as expected
* It is protected by unauthorized access at the resume
* I can watch a movie or listen to a song without interruption
* I can manage my files between devices
* I can access media files through my network

Then, covering Virtual Machines can be a future improvement, as I am at my home, not yet into a corporation, I can schedule to a future version.

I learned a lot at here, it also was the greatest achievement, plus the saving energy will be a good benefit.

---
## Conclusion 🎯

The purpose at the beginning was accomplished a many time ago.
The hibernate automated process now can ask:

> *Can I hibernate safely now?* 🤔

If I am watching something, the answer is "NO". ❌ <br>
If I am manage some files between devices, the answer is "NO". ❌ <br>
If someway I am doing something I often do, the answer will be "NO". ❌ <br>
If I am doing nothing at the device, then "You can hibernate". ✅

> _And now there are more cases that the answer is "NO" ❌. See the new cases here ⇾ [New services in the Homelab, new watchers](./UPDATE.md#new-services-in-the-homelab-new-watchers)_

To monitor more closely about the processes, I switched the `echo` command through the script by `logger -t auto-hibernate`.

Now I can verify the `journal` to know if a strange behavior happens to the script execution, running:

```bash
# -t to mark the specific process
# -n to return the last 50 lines
journalctl -t auto-hibernate -n 50
```

I decided here to take a break, but it is open to future improvement.

I hope that the energy at the end of the months decreases.

After I can bring some result of this case, maybe as a dashboard, why not? Thinking...
