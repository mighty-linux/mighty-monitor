# mighty-monitor — Mini-UME Monitor

> A hands-on Linux / Docker / Monitoring project.
> Built step-by-step on Ubuntu 26.04.1 LTS (VM), by someone learning Linux for real telecom work.
> Every command in this document was actually run. Every error in this document actually happened — and was fixed.

**What it does, every 30 minutes, automatically:**
1. Checks Disk, Memory, CPU, Network
2. Raises an ALARM if Disk is > 80% full
3. Checks NTP / Time sync — is my clock in step with a master clock?
4. Checks Docker — how many containers are running / total?
5. Writes everything to a log file: `~/mighty-monitor/logs/health.log`

**Final alarm (crontab):**
```
*/30 * * * * /home/mighty/mighty-monitor/health-check-v4.sh
```

---

## Table of Contents
- [Project Layout](#project-layout)
- [Day 1 — Basic Health Check](#day-1--basic-health-check)
- [Day 2 — Disk Alarm](#day-2--disk-alarm)
- [Day 3 — Automation with crontab](#day-3--automation-with-crontab)
- [Day 4 — NTP / Time Check](#day-4--ntp--time-check)
- [Day 5 — Docker Check + Installing Docker](#day-5--docker-check--installing-docker)
- [Day 6 — First Container + Testing All 3 Docker Branches](#day-6--first-container--testing-all-3-docker-branches)
- [Mistakes and Fixes — The Most Important Chapter](#mistakes-and-fixes--the-most-important-chapter)
- [Full Scripts — Copy-Paste Ready](#full-scripts--copy-paste-ready)
- [How to Put This on GitHub](#how-to-put-this-on-github)
- [What I Learned / Next Project](#what-i-learned--next-project)

---

## Project Layout

```
~/mighty-monitor/
├── health-check.sh      # Day 1 — basic check
├── health-check-v2.sh   # Day 2 — + disk alarm
├── health-check-v3.sh   # Day 4 — + NTP / time check
├── health-check-v4.sh   # Day 5 + Day 6 — + Docker check (LIVE version)
└── logs/
    └── health.log       # The notebook where every run writes
```

**Rule we followed the whole project:**
Never delete the old version. Always `cp` (copy) to a new version.
`cp health-check-v2.sh health-check-v3.sh` = Save As in Word.
If v3 breaks, v2 is still there.

**Important vocabulary:**
- `~` = my home folder. For user `mighty`, `~` = `/home/mighty`
- `~/mighty-monitor` = `/home/mighty/mighty-monitor`
- `>>` = append — add to the end of a file, do NOT erase it
- `>` = overwrite — erase and replace. Dangerous. We never use `>` for the log.
- `LOGFILE` = a box (variable) inside the script that holds the path to `health.log`
- `chmod +x` = give a file permission to run as a program

---

## Day 1 — Basic Health Check

### Goal
Make a script that checks Disk, Memory, CPU, Network and writes the result to a log file.

### Commands we ran

```bash
mkdir -p ~/mighty-monitor/logs
cd ~/mighty-monitor
```

- `mkdir` = **m**a**k**e **dir**ectory — make a folder
- `-p` = **p**arents — make parent folders too if they don't exist, and don't complain if they already exist
- `~/mighty-monitor/logs` = make a folder `logs` inside `mighty-monitor`
- `cd` = **c**hange **d**irectory — go stand in that folder

```bash
cat > health-check.sh << 'EOF'
#!/bin/bash
# Day 1: Basic Health Check

LOGFILE="$HOME/mighty-monitor/logs/health.log"

echo "========== Health Check: $(date) ==========" >> "$LOGFILE"
echo "--- DISK ---" >> "$LOGFILE"
df -h / >> "$LOGFILE"
echo "--- MEMORY ---" >> "$LOGFILE"
free -h >> "$LOGFILE"
echo "--- CPU ---" >> "$LOGFILE"
uptime >> "$LOGFILE"
echo "--- NETWORK ---" >> "$LOGFILE"
ping -c 1 8.8.8.8 >> "$LOGFILE" 2>&1
echo "" >> "$LOGFILE"
EOF
```

This looks like magic at first. It is not. Let's break it down:

- `cat > health-check.sh << 'EOF'` = “Take everything I type next, and write it into a file called `health-check.sh`, until I type `EOF` alone on a line.”
  - `cat` = con**cat**enate — join / print text
  - `>` = overwrite — erase the file if it exists, then write fresh
  - `<< 'EOF'` = heredoc — “keep reading until you see EOF”. `EOF` = End Of File.
  - The `'EOF'` with quotes means: “Do NOT expand `$` variables now. Keep them as written, so they expand later when the script runs.”

- `#!/bin/bash` = Shebang. Pronounced “she-bang”. It tells Linux: “Run this file with `/bin/bash`.” Without it, Linux doesn't know this is a bash script.

- `# Day 1: Basic Health Check` = Comment. `#` means “Computer, ignore this line. This is for humans.”

- `LOGFILE="$HOME/mighty-monitor/logs/health.log"` = Create a box called `LOGFILE` and put the log path inside it.
  - `$HOME` = my home folder, `/home/mighty`
  - From now on, whenever the script says `"$LOGFILE"`, it means that path. If we ever move the log, we change it in ONE place, not 20 places.

- `echo "========== Health Check: $(date) ==========" >> "$LOGFILE"`
  - `echo` = print this text
  - `$(date)` = run the `date` command now, and paste its result here. Example: `Mon Dec  7 12:32:01 PM WAT 2026`
  - `>> "$LOGFILE"` = add this line to the end of the log file. Not erase, add.
  - This line is the title / separator for each run. It lets us find runs later with `grep "Health Check:"`.

- `echo "--- DISK ---" >> "$LOGFILE"` = Write a section title in the log.

- `df -h / >> "$LOGFILE"`
  - `df` = **d**isk **f**ree — how much disk is free / used?
  - `-h` = **h**uman-readable — show `26G` instead of `27487812` blocks. Human = GB, MB.
  - `/` = check the root disk, the main disk. Not a USB, not a folder.
  - Real output: `DISK / is 26% full` in later versions. On Day 1 we saw the raw `df` table.

- `free -h >> "$LOGFILE"`
  - `free` = how much memory (RAM) is free / used?
  - `-h` = human-readable again.
  - Real output: `Mem: 5.2Gi total, 1.2Gi used, 4.1Gi available`

- `uptime >> "$LOGFILE"`
  - `uptime` = how long has this computer been on, and how busy is the CPU?
  - Real output: `... load average: 0.12, 0.10, 0.08` + `... 97.01 idle`

- `ping -c 1 8.8.8.8 >> "$LOGFILE" 2>&1`
  - `ping` = “Are you there?” Send a tiny packet and wait for a reply. Like knocking on a door.
  - `-c 1` = **c**ount 1 — send only 1 packet, then stop. Without `-c 1`, ping runs forever.
  - `8.8.8.8` = Google's DNS server. A well-known address that is almost always up. We ping it to prove “Internet works.”
  - `>> "$LOGFILE"` = send normal output to the log
  - `2>&1` = also send ERROR output to the same place. `2` = errors, `>&1` = “send errors to the same place as normal output.” Without this, errors would go to the screen and not to the log, and we would lose them.

- `echo "" >> "$LOGFILE"` = Write a blank line. So the next run doesn't stick to this one.

- `EOF` = “I am finished typing. Close the file.”

### Make it runnable and run it

```bash
chmod +x health-check.sh
./health-check.sh
cat ~/mighty-monitor/logs/health.log
```

- `chmod +x health-check.sh` = **ch**ange **mod**e, add e**x**ecutable. Give the file permission to run as a program. Without this, Linux says `Permission denied`.
- `./health-check.sh` = run it. `./` = “in this folder.” It means “don't search the whole system, run the file right here.”
- `cat` = show the whole file. On Day 1 we used `cat` to see the log.

**Day 1 result:** A log file that grows every time we run the script. That is a monitor.

---

## Day 2 — Disk Alarm

### Goal
Don't just report disk usage. **Judge** it. If disk is > 80% full, write `ALARM`. If not, write `OK`.

### Why 80%?
- 0%–79% = comfortable, plenty of space
- 80%–89% = warning, start cleaning, tell someone
- 90%–100% = danger, services can crash, logs can't write, database can't grow
- 80% is the industry standard warning line. We use it here.

### Commands

```bash
cd ~/mighty-monitor
cp health-check.sh health-check-v2.sh
```

- `cp` = **c**o**p**y. `cp health-check.sh health-check-v2.sh` = copy v1, call the copy v2. Save As.

### What we added to v2

Inside `health-check-v2.sh`, after the disk check, we added:

```bash
DISK_USED=$(df / | tail -n 1 | awk '{print $5}' | tr -d '%')
```

This is the line that felt like magic. Let's break it into pieces, left to right, like a pipe in plumbing:

1. `df /` = show disk info for `/`. Output has 2 lines: header + data.
   ```
   Filesystem      Size  Used Avail Use% Mounted on
   /dev/sda2        59G   15G   42G  26% /
   ```

2. `| tail -n 1` = `|` = pour the output into the next command. `tail -n 1` = show only the **last 1 line**. So we throw away the header, keep only:
   ```
   /dev/sda2        59G   15G   42G  26% /
   ```

3. `| awk '{print $5}'` = `awk` = a tool that splits a line into columns by spaces. `$5` = 5th column. Columns: 1=`/dev/sda2`, 2=`59G`, 3=`15G`, 4=`42G`, 5=`26%`, 6=`/`. So `$5` = `26%`.

4. `| tr -d '%'` = `tr` = **tr**anslate / delete characters. `-d '%'` = **d**elete the `%` character. So `26%` becomes `26`. Just a number.

5. `DISK_USED=$( ... )` = run everything inside `$(...)`, take the result (`26`), and store it in a box called `DISK_USED`.

So after that line: `DISK_USED` = `26`.

Next:

```bash
echo "DISK / is $DISK_USED% full" >> "$LOGFILE"

if [ "$DISK_USED" -gt 80 ]; then
  echo "🚨 ALARM: Disk is over 80% full!" >> "$LOGFILE"
else
  echo "✅ OK: Disk is fine" >> "$LOGFILE"
fi
```

- `echo "DISK / is $DISK_USED% full"` = write `DISK / is 26% full` in the log. `$DISK_USED` is replaced by `26`.
- `if [ "$DISK_USED" -gt 80 ]; then` = IF the number in the box is **g**reater **t**han 80, then do this:
  - `-gt` = greater than. Other comparisons: `-lt` = less than, `-eq` = equals, `-ge` = greater or equal.
  - `[ ... ]` = test. It asks a yes/no question.
- `echo "🚨 ALARM: ..."` = write the ALARM line.
- `else` = otherwise, if the test was NO:
- `echo "✅ OK: Disk is fine"` = write the OK line.
- `fi` = end of IF. `fi` is `if` backwards. That's how bash closes an if.

### Test v2

```bash
chmod +x health-check-v2.sh
./health-check-v2.sh
tail -n 20 ~/mighty-monitor/logs/health.log
```

- `tail -n 20` = show the **last 20 lines** of the log. Much better than `cat` when the log is long.

**Real output on our VM:**
```
DISK / is 26% full
✅ OK: Disk is fine
```
26 is less than 80, so OK. Correct.

---

## Day 3 — Automation with crontab

### Goal
Stop running the script by hand. Make the computer run it by itself, every 30 minutes, even if we are asleep.

### What is cron?
`cron` = a background service (a daemon) that is like an alarm clock for the computer.
`crontab` = **cron table** — the list of alarms.
Each line in crontab = one alarm: “At this time, run this command.”

### The crontab format — the 5 stars

```
*  *  *  *  *  command
|  |  |  |  |
|  |  |  |  +-- Day of week (0-7, 0 and 7 = Sunday)
|  |  |  +----- Month (1-12)
|  |  +-------- Day of month (1-31)
|  +----------- Hour (0-23)
+-------------- Minute (0-59)
```

Examples:
- `*/2 * * * *` = every 2 minutes. `*/2` = “every 2nd minute”
- `*/30 * * * *` = every 30 minutes — at :00 and :30
- `0 8 * * *` = every day at 08:00
- `0 0 * * 0` = every Sunday at midnight

### Commands

```bash
crontab -l
```

- `crontab -l` = **l**ist my alarms. Show me what I have.

At first we used every 2 minutes to test quickly:

```bash
printf '*/2 * * * * /home/mighty/mighty-monitor/health-check-v2.sh\n' | crontab -
```

- `printf '... \n'` = print this text, with a newline (`\n`) at the end. crontab needs the newline, otherwise it ignores the last line.
- `| crontab -` = pour that text into `crontab -`. `-` means “read from what I pour in, not from a file.”
- So this **replaces** all alarms with this one line. Dangerous if you have other alarms — but we had none, so it was safe.

Then we checked:

```bash
crontab -l
```

Should show:
```
*/2 * * * * /home/mighty/mighty-monitor/health-check-v2.sh
```

We watched it work:

```bash
grep "Health Check:" ~/mighty-monitor/logs/health.log | tail -n 10
```

- `grep "Health Check:"` = find only lines that contain `Health Check:`
- `| tail -n 10` = show only the last 10

Real output:
```
========== Health Check: 2026-12-07 12:22:01 ==========
========== Health Check: 2026-12-07 12:24:01 ==========
========== Health Check: 2026-12-07 12:26:01 ==========
========== Health Check: 2026-12-07 12:28:01 ==========
========== Health Check: 2026-12-07 12:30:01 ==========
========== Health Check: 2026-12-07 12:32:01 ==========
```
Every 2 minutes, by itself. Day 3 worked.

### The 6-minute gap mystery — and why it was NOT a bug

Later we saw:
- System time: `Mon Dec  7 12:38:06 PM WAT 2026`
- Last log: `12:32:01`
- Gap: `12:38:06 - 12:32:01 = 6 minutes 5 seconds`

We thought: “Did cron stop? We should have seen 12:34, 12:36, 12:38.”

Then we ran `crontab -l` and saw we had already switched to `*/30`.

With `*/30`, cron only runs at `:00` and `:30`.
- The `12:32` run was the last `*/2` run before the switch.
- The next run would be at `13:00`, not at `12:34`.

So a 6-minute gap was **expected**. Lesson: **Always check `crontab -l` before assuming cron is broken.**

### Switch to every 30 minutes (final, less noisy)

```bash
printf '*/30 * * * * /home/mighty/mighty-monitor/health-check-v2.sh\n' | crontab -
crontab -l
```

- Same trick, just `*/2` → `*/30`.

**Day 3 result:** Monitor runs by itself every 30 minutes. We can sleep and it still watches.

---

## Day 4 — NTP / Time Check

### Goal
Add a time check. Is my clock in step with a master clock, or drifting alone?

### What is NTP, in plain English?

Every computer has a clock. But that clock drifts — like a wristwatch that gains 1 minute every week.

If you have 1 computer, small drift doesn't matter.
If you have UME + OLT + ONU + 100 devices, and each has a different time, alarms and logs don't line up. You can't tell what happened first.

NTP = **Network Time Protocol**. It means: “Ask the master clock what time it is, and fix your own clock to match.”

On UME, NTP servers are `10.200.202.10` and `10.199.202.10` (plus older `192.168.15.62`, `192.168.15.126`).
On our VM, the master is Ubuntu's NTP server, e.g. `ntp-nts-3.ps5.canonical.com`.

### Step 1 — Check by hand (all read-only, change nothing)

```bash
timedatectl
timedatectl timesync-status
date
```

- `timedatectl` = show my clock settings.
- `timedatectl timesync-status` = show details: which master, how far off?
- `date` = what time do I think it is?

**First output — healthy:**
```
Local time: Mon 2026-12-07 12:55:47 WAT
Universal time: Mon 2026-12-07 11:55:47 UTC
RTC time: Mon 2026-12-07 11:55:47
Time zone: Africa/Lagos (WAT, +0100)
System clock synchronized: yes
NTP service: active
RTC in local TZ: no
```

Line by line:
- `Local time: 12:55:47 WAT` = time on screen, Lagos time.
- `Universal time: 11:55:47 UTC` = same moment, world time, no timezone.
- `12:55 - 11:55 = 1 hour` = matches `+0100` below.
- `RTC time` = Real Time Clock. Battery clock on motherboard. Keeps ticking when computer is off. In UTC, correct.
- `Time zone: Africa/Lagos (WAT, +0100)` = add 1 hour to UTC to get Lagos.
- `System clock synchronized: yes` = **THE BIG ONE.** “Yes, I talked to a master clock recently, I am in step.” If this says `no`, that's the UME problem.
- `NTP service: active` = NTP is ON.
- `RTC in local TZ: no` = hardware clock is kept in UTC, not local time. Correct for Linux. Leave it.

**Second command failed:**
```
Command requires systemd-timesyncd.service, but it is not available
```

We didn't break anything. It means the *detailed* tool needs a service called `systemd-timesyncd`, and that service is NOT running on our VM.

So where does `synchronized: yes` come from? From another worker. We had to find it:

```bash
systemctl is-active systemd-timesyncd
systemctl is-active chrony
which chronyc
chronyc tracking
```

- `systemctl is-active systemd-timesyncd` = is timesyncd running? Answer: `inactive`
- `systemctl is-active chrony` = is chrony running? Answer: `active` — **chrony is our real NTP worker.**
- `which chronyc` = do I have the chrony tool? Answer: `/usr/bin/chronyc`
- `chronyc tracking` = ask chrony for its health report.

**`chronyc tracking` — healthy:**
```
Reference ID    : 97BD8E7B (ntp-nts-3.ps5.canonical.com)
Stratum         : 3
Ref time (UTC)  : Mon Dec 07 13:51:24 2026
System time     : 0.000087200 seconds slow of NTP time
Last offset     : +0.000023455 seconds
RMS offset      : 0.001636967 seconds
Frequency       : 525.440 ppm slow
Residual freq   : -0.002 ppm
Skew            : 1.505 ppm
Root delay      : 0.110821278 seconds
```

- `Reference ID: ntp-nts-3.ps5.canonical.com` = my master clock. Like UME asking `10.200.202.10`.
- `Stratum: 3` = how many steps from the atomic clock. 1 = directly connected to atomic clock. 2 = asks 1. 3 = asks 2. 3 is normal and healthy.
- `System time: 0.000087200 seconds slow` = 87 microseconds slow. A microsecond = one-millionth of a second. 87 of them = nothing. Excellent.
  - Scale: < 0.01s = excellent. 0.1s = OK. 1s = worry. 5s = bad, logs misalign.
- `Last offset: +0.000023455` = last correction was 23 microseconds. Tiny.
- `RMS offset: 0.001636967` = average wobble = 1.6 milliseconds. Still tiny.
- `Root delay: 0.110821278` = message round-trip to master = 110ms. Normal network delay.

**`chronyc sources` — the list of masters:**
```
MS Name/IP address         Stratum Poll Reach LastRx Last sample
===============================================================================
^* ntp-nts-2.ps5.canonical.com  2   6    377    57  -1207us[-1207us] +/-   60ms
^* ntp-nts-3.ps5.canonical.com  2   6    377   252   -493us[ -493us] +/-   60ms
^+ ntp-nts-2.ps5.canonical.com  2   6    377    57   +18ms[  +18ms] +/-  133ms
^+ ntp-nts-3.ps5.canonical.com  2   6    377    54  +2530us[+2530us] +/-  117ms
^+ ntp-nts-1.ps5.canonical.com  2   6    377    58  +3404us[+3404us] +/-   65ms
```

- `MS` column: `^*` = `*` = **this is my current master**. `^+` = `+` = good backup. `^` alone = just means “this is a server.”
- We have 1 master + 4 good backups. That's why it heals itself.
- `Stratum: 2` for masters → we are Stratum 3 because we ask them. 2 + 1 = 3.
- `Poll: 6` = how often we ask. 2^6 = 64 seconds.
- `Reach: 377` = perfect. In octal, 377 = “last 8 asks, 8 answers.” `0` would mean “no answer at all” — like the timeout we saw on UME's NTP test.
- `LastRx` = seconds since last heard from this master.
- `Last sample` = how far off was it last time. All microseconds to milliseconds. Excellent.

### Step 2 — Create v3 from v2

```bash
cd ~/mighty-monitor
cp health-check-v2.sh health-check-v3.sh
ls -l
```

### Step 3 — Add the NTP section to v3 (CORRECTED version)

Our first version used `timesync-status`. That never works here because `timesyncd` is `inactive`. We fixed it to use `chronyc tracking`.

```bash
cat >> health-check-v3.sh << 'EOF'

# --- DAY 4: NTP / TIME CHECK ---
echo "" >> "$LOGFILE"
echo "--- NTP / TIME ---" >> "$LOGFILE"
date >> "$LOGFILE"
timedatectl | grep -E "System clock synchronized|NTP service|Time zone" >> "$LOGFILE"
chronyc tracking 2>/dev/null | grep -E "Reference ID|Stratum|System time|Last offset|Root delay" >> "$LOGFILE"
EOF
cat health-check-v3.sh
```

Line by line:
- `cat >> health-check-v3.sh << 'EOF'` = add to end of v3 until `EOF`
- `# --- DAY 4: NTP / TIME CHECK ---` = comment, label for humans
- `echo "" >> "$LOGFILE"` = blank line
- `echo "--- NTP / TIME ---" >> "$LOGFILE"` = title
- `date >> "$LOGFILE"` = what time do I think it is?
- `timedatectl | grep -E "System clock synchronized|NTP service|Time zone" >> "$LOGFILE"`
  - `timedatectl` = show all clock settings
  - `|` = pour into `grep`
  - `grep -E "A|B|C"` = keep only lines with A OR B OR C
  - So we keep only 3 lines, throw away the rest.
- `chronyc tracking 2>/dev/null | grep -E "Reference ID|Stratum|System time|Last offset|Root delay" >> "$LOGFILE"`
  - `chronyc tracking` = ask chrony for health report
  - `2>/dev/null` = if error, throw it away, don't pollute log
  - `| grep -E "..."` = keep only the 5 lines we care about
  - `>> "$LOGFILE"` = write them to log

### Step 4 — Test v3 by hand

```bash
chmod +x health-check-v3.sh
./health-check-v3.sh
tail -n 30 ~/mighty-monitor/logs/health.log
```

### The real outage v3 caught

At 16:24, v3 logged:
```
--- NTP / TIME ---
Mon Dec  7 04:24:26 PM WAT 2026
System clock synchronized: no
NTP service: active
Reference ID    : 00000000 ()
Stratum         : 0
System time     : 0.000000073 seconds fast of NTP time
Last offset     : +0.001152135 seconds
Root delay      : 1.000000000 seconds
```

Compare to healthy:
- `synchronized: no` (was `yes`) = “I am NOT in step. I am alone.”
- `NTP service: active` = ON, but not CONNECTED. Like WiFi ON but not connected to any WiFi.
- `Reference ID: 00000000 ()` = no master. Empty.
- `Stratum: 0` = “I have no master, I am lost.” Not 3.
- `System time: 0.000000073` = IGNORE this when Stratum is 0. It has nothing to compare against.
- `Root delay: 1.000000000` = fake round number. Means “I tried, I timed out.” Real delay was 0.11s before.

**Why?** VM was paused / slept / suspended between 12:55 and 16:24. Clock jumped. Chrony said “I don't trust this, let me re-find a master.”

A few minutes later, it healed itself:
```
System clock synchronized: yes
Reference ID : B97D0E7A (ntp-nts-2.ps5.canonical.com)
Stratum : 3
System time : 0.000088315 seconds slow
```
It switched master from `ntp-nts-3` to `ntp-nts-2` because 2 was slightly better. Normal. UME does the same with 2 NTP servers.

**Lesson:** Without v3, we would never have known it lost sync at 16:24. That is what a monitor is for.

### Step 5 — Switch alarm to v3

```bash
printf '*/30 * * * * /home/mighty/mighty-monitor/health-check-v3.sh\n' | crontab -
crontab -l
```

**Day 4 result:** Monitor now tells us if clock is synced, who the master is, how far off we are.

---

## Day 5 — Docker Check + Installing Docker

### Goal
Teach the monitor to count containers, like `docker ps` on paas-controller-1 (277 containers, all Up).

### Step 1 — Check if Docker exists (read-only)

```bash
docker --version
docker ps
docker ps -a
```

- `docker --version` = do I have Docker? First time: `Command 'docker' not found, but can be installed with: sudo apt install docker.io # version 29.1.3-Ubuntu4.1`
- `docker ps` = show only RUNNING containers
- `docker ps -a` = show ALL containers, running + stopped. `-a` = all. See Day 6 chapter for full explanation.

### Step 2 — Install Docker

**Warning:** These WILL change the system. That's expected. This is on VM, NOT on UME, so safe.

```bash
sudo apt update
```

- `sudo` = do as admin. On VM, `sudo` works. On UME it doesn't — that's why we use `su - root` there.
- `apt` = Ubuntu's app store, command-line version.
- `update` = refresh the list of apps. Does NOT install anything yet. Like refreshing the app store page.

```bash
sudo apt install -y docker.io
```

- `sudo apt install` = install this app as admin
- `docker.io` = Docker's name in Ubuntu's store. Version 29.1.3, tested for Ubuntu 26.04.
- `-y` = yes, don't stop and ask `Do you want to continue? [Y/n]`

Takes 1-3 minutes, downloads ~100MB.

```bash
sudo systemctl enable --now docker
sudo systemctl status docker --no-pager | head -n 10
```

- `systemctl` = service manager. Starts/stops background workers.
- `enable` = start automatically on every boot.
- `--now` = also start RIGHT NOW.
- Second line = show if Docker is running. Look for `Active: active (running)` in green.

### Step 3 — Fix the permission problem BEFORE it bites

On paas-controller-1, running `docker ps` as `pict` gave `permission denied`, and we had to use `su - root`. Same thing would happen here. Fix it:

```bash
sudo usermod -aG docker $USER
```

- `usermod` = **u**ser **mod**ify — change user settings
- `-aG` = **a**ppend to **G**roup — add to a group, don't remove from others. `-a` is critical. Without it, you'd lose all other groups.
- `docker` = group name
- `$USER` = your username, `mighty`. Computer fills it in.

This only takes effect after logout/login, OR with `newgrp` in same terminal:

```bash
newgrp docker
```

- `newgrp docker` = “In THIS terminal only, pretend I just logged in with the new docker group.” No output = normal.

**But `newgrp` failed:**
```
Command 'newgrp' not found, but can be installed with:
sudo apt install util-linux-extra
```

We typed it correctly. The tool itself was not installed. `newgrp` lives in a box called `util-linux-extra`. Ubuntu minimal install didn't include it.

Fix A (fastest):
```bash
sudo apt install -y util-linux-extra
newgrp docker
```

Fix B (simplest, no new tool):
1. Close terminal
2. Log out of Ubuntu → Log back in as `mighty`
3. Open new terminal — group is now active for real.

How to prove group membership (read-only):
```bash
id
groups
getent group docker
```
- `id` = show user + groups. Look for `docker`.
- `groups` = just group names.
- `getent group docker` = should show `docker:x:1001:mighty` — your name at end = you were added.

### Step 4 — Prove Docker works

```bash
docker --version
docker ps
docker run hello-world
```

- `docker --version` should now say `Docker version 29.1.3, build 29.1.3-0ubuntu4.1` — WITHOUT `sudo`. That proves group fix worked.
- `docker ps` should show empty table, just header — 0 containers. Correct, we haven't created any yet.
- `docker run hello-world` = official test. Downloads tiny `hello-world` image, runs it, prints:
  ```
  Hello from Docker!
  This message shows that your installation appears to be working correctly.
  ```
  Then container stops. That is the whole test.

### Step 5 — Create v4 from v3

```bash
cd ~/mighty-monitor
cp health-check-v3.sh health-check-v4.sh
ls -l
```

### Step 6 — Add Docker section to v4

```bash
cat >> health-check-v4.sh << 'EOF'

# --- DAY 5: DOCKER CHECK ---
echo "" >> "$LOGFILE"
echo "--- DOCKER ---" >> "$LOGFILE"
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker: not installed" >> "$LOGFILE"
else
  echo "Docker version: $(docker --version 2>/dev/null)" >> "$LOGFILE"
  RUNNING=$(docker ps -q 2>/dev/null | wc -l)
  TOTAL=$(docker ps -a -q 2>/dev/null | wc -l)
  echo "Containers running: $RUNNING" >> "$LOGFILE"
  echo "Containers total: $TOTAL" >> "$LOGFILE"
  if [ "$RUNNING" -eq 0 ] && [ "$TOTAL" -gt 0 ]; then
    echo "⚠️ ALARM: No containers running, but $TOTAL exist (all stopped)" >> "$LOGFILE"
  elif [ "$TOTAL" -eq 0 ]; then
    echo "ℹ️ INFO: No containers on this machine" >> "$LOGFILE"
  else
    echo "✅ OK: $RUNNING / $TOTAL containers running" >> "$LOGFILE"
  fi
fi
EOF
cat health-check-v4.sh
```

Line by line, no magic:

- `if ! command -v docker >/dev/null 2>&1; then`
  - `command -v docker` = “does `docker` command exist?”
  - `!` = NOT. `if !` = “if Docker does NOT exist”
  - `>/dev/null 2>&1` = throw away output, we only care yes/no.
- `echo "Docker: not installed"` = if no Docker, write that and skip rest. This is why v4 won't crash on a machine without Docker.
- `else` = otherwise, Docker DOES exist:
- `echo "Docker version: $(docker --version 2>/dev/null)"`
  - `$( ... )` = run command inside, paste result here. So `$(docker --version)` becomes `Docker version 29.1.3...`
  - Note: this prints “Docker version: Docker version...” twice. That's a small wording bug we kept. We can fix it later by removing the first “Docker version:”. Not an error, just double words.
- `RUNNING=$(docker ps -q 2>/dev/null | wc -l)`
  - `docker ps -q` = list only running containers, `-q` = **q**uiet, only IDs, no table header. On UME this would print 277 IDs.
  - `| wc -l` = **w**ord **c**ount, **l**ines = count lines. So `RUNNING` becomes a number, like `0` or `277`.
  - `RUNNING=$(...)` = save number in box `RUNNING`.
- `TOTAL=$(docker ps -a -q 2>/dev/null | wc -l)` = same, but `-a` = all, running + stopped.
- `echo "Containers running: $RUNNING"` / `echo "Containers total: $TOTAL"` = write numbers to log.
- `if [ "$RUNNING" -eq 0 ] && [ "$TOTAL" -gt 0 ]; then`
  - `-eq 0` = equals 0. `-gt 0` = greater than 0. `&&` = AND.
  - “If 0 running AND total > 0” = all exist but all stopped. Bad on UME.
- `echo "⚠️ ALARM: ..."` = write alarm.
- `elif [ "$TOTAL" -eq 0 ]; then` = otherwise, if total is 0 — no containers at all. Normal for fresh VM.
- `echo "ℹ️ INFO: No containers on this machine"` = write info.
- `else` = otherwise, some are running.
- `echo "✅ OK: $RUNNING / $TOTAL containers running"` = write OK, e.g. `✅ OK: 1 / 1`.
- `fi` / `fi` = close inner if, then outer if.

### Step 7 — Test v4 by hand

```bash
chmod +x health-check-v4.sh
./health-check-v4.sh
tail -n 35 ~/mighty-monitor/logs/health.log
```

Expected (before Day 6, no containers yet):
```
--- DOCKER ---
Docker version: Docker version 29.1.3, build 29.1.3-0ubuntu4.1
Containers running: 0
Containers total: 0
ℹ️ INFO: No containers on this machine
```

Pass = v4 didn't crash, handled 0 correctly.

### Step 8 — Switch alarm to v4

Only AFTER test passes:

```bash
printf '*/30 * * * * /home/mighty/mighty-monitor/health-check-v4.sh\n' | crontab -
crontab -l
```

Should show:
```
*/30 * * * * /home/mighty/mighty-monitor/health-check-v4.sh
```

**Day 5 result:** Monitor now checks Docker version + running/total + INFO/OK/ALARM.

---

## Day 6 — First Container + Testing All 3 Docker Branches

### Goal
Make monitor go from `0 / 0` to `1 / 1`. Prove all 3 branches work in real life.

### What is a container, in plain English?

- VM = whole house — walls, kitchen, bathroom, heavy.
- Container = one room inside the house — just enough to do one job, light and fast.
- VM = house. Docker = landlord. `alpine` image = blueprint. `mighty-sleeper` container = real room built from blueprint.

On paas-controller-1, UME has 277 rooms. Today we build 1 room.

### `docker ps` vs `docker ps -a` — The Key Difference

- `docker ps` = show only OPEN apps — only RUNNING containers. Status = `Up ...`
- `docker ps -a` = show ALL apps — open + closed + crashed. `-a` = all.

Columns in `docker ps -a`:
1. `CONTAINER ID` = number plate, e.g. `03c3c2f66ee4`. Can use instead of name: `docker stop 03c3c2f66ee4`
2. `IMAGE` = blueprint, e.g. `alpine`. On UME: `ume-controller`, `postgres`, etc.
3. `COMMAND` = job it was told to do, e.g. `"sleep infinity"`
4. `CREATED` = how long ago it was BORN. Does NOT change on stop/start.
5. `STATUS` = most important. `Up 2 minutes` = running. `Exited (0) 1 minute ago` = stopped cleanly. `Exited (1)` = crashed with error — investigate on UME.
6. `PORTS` = doors opened. Ours empty, `sleep` needs no door. On UME: `18001/tcp`, `8080/tcp` — the 3 doors.
7. `NAMES` = name you gave, e.g. `mighty-sleeper`. If no name, Docker gives random funny name like `happy_einstein`.

Use `docker ps` for daily health: “Is UME up?”
Use `docker ps -a` for troubleshooting: “It disappeared from `ps`. Did it crash? Can I restart it with `docker start`? Should I delete it with `docker rm`?”

### Step 1 — Create the container

```bash
docker run -d --name mighty-sleeper alpine sleep infinity
```

- `docker run` = create + start a container
- `-d` = **d**etached — run in background, don't lock my terminal
- `--name mighty-sleeper` = call it this. `--name` = “call it this.”
- `alpine` = image / blueprint. Tiny Linux, ~7MB. Downloads in seconds.
- `sleep infinity` = job inside: “do nothing, sleep forever.” Uses almost no CPU/RAM, just stays `Up`.

**Why NOT `hello-world` for this test?**
`hello-world` prints Hello and immediately stops. Then we'd get:
```
Running: 0, Total: 1, ⚠️ ALARM: all stopped
```
That ALARM would be correct, but not the happy test we want. We want a container that **stays running**, like UME's.

First run output:
```
Unable to find image 'alpine:latest' locally
Pulling...
Digest: sha256:...
Status: Downloaded newer image for alpine:latest
<long ID>
```
Normal. Second time, instant — blueprint already there.

### Step 2 — Prove it is running

```bash
docker ps
docker ps -a
docker inspect mighty-sleeper --format '{{.State.Status}} {{.Name}}'
```

- `docker ps` should show 1 row: `mighty-sleeper`, `Up ...`
- `docker ps -a` should also show 1 row — same one.
- Third line should answer `running /mighty-sleeper`. `/` in front of name is normal.

### Step 3 — Run v4, see monitor change

```bash
cd ~/mighty-monitor
./health-check-v4.sh
grep -A 6 "DOCKER" ~/mighty-monitor/logs/health.log | tail -n 7
```

- `grep -A 6 "DOCKER"` = find `--- DOCKER ---` and show 6 lines **A**fter it
- `| tail -n 7` = show last 7 = newest DOCKER block

Expected:
```
--- DOCKER ---
Docker version: Docker version 29.1.3, build 29.1.3-0ubuntu4.1
Containers running: 1
Containers total: 1
✅ OK: 1 / 1 containers running
```
On paas-controller-1, same logic would say `✅ OK: 277 / 277`.

### Step 4 — Bonus test: Prove ALARM branch works (on purpose)

This is something you can NEVER do on UME. On VM, safe.

```bash
docker stop mighty-sleeper
docker ps
./health-check-v4.sh
grep -A 6 "DOCKER" ~/mighty-monitor/logs/health.log | tail -n 7
```

- `docker stop mighty-sleeper` = stop it. Docker echoes name back: `mighty-sleeper`
- `docker ps` = header only, 0 rows. Nothing running.
- `docker ps -a` (if you ran it) = 1 row, `Exited (0)`. Still exists, just stopped.
- New DOCKER block:
```
Containers running: 0
Containers total: 1
⚠️ ALARM: No containers running, but 1 exist (all stopped)
```
Correct. On UME, this would mean “All 277 down, UME dead.” Here, just a test.

Now start it again:

```bash
docker start mighty-sleeper
docker ps
./health-check-v4.sh
grep -A 6 "DOCKER" ~/mighty-monitor/logs/health.log | tail -n 7
```

- `docker start mighty-sleeper` = wake up SAME container, don't create new one. Echoes name back.
- `docker ps`:
```
CONTAINER ID   IMAGE    COMMAND          CREATED         STATUS                PORTS   NAMES
03c3c2f66ee4   alpine   "sleep infinity"   19 minutes ago   Up Less than a second             mighty-sleeper
```
- `CREATED: 19 minutes ago` = born 19 min ago, when we did `docker run`. Stop/start does NOT make a new container.
- `STATUS: Up Less than a second` = awake for 1 second this time, since we just did `docker start`.
- Like a person: born 30 years ago, awake 5 minutes since nap.
- If we had done `docker run` again, we'd get a SECOND container, new ID, `CREATED: Less than a second` too. But we did `start` correctly — same one.
- New DOCKER block back to:
```
Containers running: 1
Containers total: 1
✅ OK: 1 / 1 containers running
```

### All 3 branches — tested in real life

| State | Running / Total | Log line |
|-------|-----------------|----------|
| Before Day 6, nothing created | 0 / 0 | `ℹ️ INFO: No containers on this machine` |
| Day 6, created | 1 / 1 | `✅ OK: 1 / 1 containers running` |
| Day 6, stopped on purpose | 0 / 1 | `⚠️ ALARM: No containers running, but 1 exist (all stopped)` |
| Day 6, restarted | 1 / 1 | `✅ OK: 1 / 1 containers running` |

### Useful commands for later

```bash
docker stop mighty-sleeper   # stop it
docker start mighty-sleeper  # start same one again
docker rm -f mighty-sleeper  # delete it completely, back to 0 / 0
docker logs mighty-sleeper   # show what it printed (ours prints nothing, it just sleeps)
```

Leave `mighty-sleeper` running. Automatic run every 30 minutes will keep logging `✅ OK: 1 / 1`.

**Day 6 result:** Complete monitor. Real container. All branches proven.

---

## Mistakes and Fixes — The Most Important Chapter

Interviewers and seniors love this chapter. It proves you didn't just copy, you debugged.

### 1. `Permission denied` for Docker
- **Where:** On paas-controller-1 as `pict`, and later on VM as `mighty`.
- **Why:** By default, only `root` can talk to Docker.
- **Fix on UME:** `su - root` (because `sudo` doesn't work there)
- **Fix on VM:** `sudo usermod -aG docker $USER` + logout/login or `newgrp docker`
- **Lesson:** Same problem, different fix depending on machine. Always ask: “Which machine am I on? What works here?”

### 2. `Command 'newgrp' not found`
- **Error:** `Command 'newgrp' not found, but can be installed with: sudo apt install util-linux-extra`
- **Why:** We typed it correctly. The tool itself was not installed. `newgrp` lives in package `util-linux-extra`, not in minimal Ubuntu.
- **Fix:** `sudo apt install -y util-linux-extra` then `newgrp docker` again. OR just log out and log back in — same effect, no new tool needed.
- **Lesson:** “Command not found” does not always mean “you typed it wrong.” Sometimes it means “that tool is not installed yet.” Read the suggestion Ubuntu gives you.

### 3. `timedatectl timesync-status` failed
- **Error:** `Command requires systemd-timesyncd.service, but it is not available`
- **Why:** `timesyncd` was `inactive`. Our VM uses `chrony`, not `timesyncd`.
- **Fix:** Use `chronyc tracking` and `chronyc sources` instead. Rewrite Day 4 block to use `chronyc`.
- **Lesson:** Don't force a tool that doesn't exist on this machine. Find which worker IS running (`systemctl is-active chrony` vs `systemctl is-active systemd-timesyncd`), then use its tool.

### 4. `System clock synchronized: no`, `Stratum: 0`, `Reference ID: 00000000`
- **When:** At 16:24 on Day 4, after VM slept/paused.
- **Why:** Clock jumped. Chrony lost its master, said “I don't trust this, let me re-find a master.”
- **Fix:** Nothing. Wait 2-5 minutes. Chrony healed itself using its 4 backups, back to `yes`, `Stratum: 3`, new master `ntp-nts-2`.
- **Lesson:** A monitor's job is to CATCH this. Without v3, we would never have known. `NTP service: active` does NOT mean “connected.” It means “ON.” Like WiFi ON but not connected.

### 5. Docker errors in `LAST 5 ERRORS`
After installing Docker, log showed:
- `containerd ... skip loading plugin ... tracing endpoint not configured` = “I don't need that tracing plugin.” Info, not failure.
- `failed to load cni config ... no network config found in /etc/cni/net.d` = “No Kubernetes network config yet.” Normal on plain VM without Kubernetes.
- `dockerd ... Deleting nftables IPv4/IPv6 rules ... error="exit status 1"` = Docker tried to clean old firewall rules, found none. Normal on fresh install.
- **Lesson:** Not every ERROR in a log is a real failure. Check: “Did Docker still work? Did `docker ps` work? Did v4 log correctly?” Yes → ignore the noise.

### 6. Old label: “Health check v2 saved to...”
- v4 still prints “v2” in its first line. That's an old label from Day 2 we never updated inside the script.
- The file you ran WAS v4 — we know because of the DOCKER block. The label is just stale text.
- **Fix for GitHub version:** Change that `echo` line to say `Health check v4 saved to...` or just `Health check saved to...`. See Full Scripts below — fixed version included.

### 7. Double words: “Docker version: Docker version...”
- Our script says `echo "Docker version: $(docker --version)"`, and `docker --version` itself starts with `Docker version`.
- Result: `Docker version: Docker version 29.1.3...`
- Not an error, just double words. Fix in GitHub version: change to `echo "$(docker --version)"`.

---

## Full Scripts — Copy-Paste Ready

> These are the cleaned GitHub versions. Two tiny fixes applied vs. what we ran live:
> 1. First echo says `Health check saved to...` not `Health check v2 saved to...`
> 2. Docker version line says just `$(docker --version)` not `Docker version: $(docker --version)` — no double words.
> Logic is otherwise identical to what we tested.

### `health-check-v4.sh` — LIVE version (use this)

```bash
#!/bin/bash
# mighty-monitor — Day 1 + Day 2 + Day 3 + Day 4 + Day 5 + Day 6
# Runs every 30 minutes via crontab.
# Logs to ~/mighty-monitor/logs/health.log

LOGFILE="$HOME/mighty-monitor/logs/health.log"

echo "========== Health Check: $(date) ==========" >> "$LOGFILE"

# --- DISK ---
echo "--- DISK ---" >> "$LOGFILE"
df -h / >> "$LOGFILE"
DISK_USED=$(df / | tail -n 1 | awk '{print $5}' | tr -d '%')
echo "DISK / is $DISK_USED% full" >> "$LOGFILE"
if [ "$DISK_USED" -gt 80 ]; then
  echo "🚨 ALARM: Disk is over 80% full!" >> "$LOGFILE"
else
  echo "✅ OK: Disk is fine" >> "$LOGFILE"
fi

# --- MEMORY ---
echo "" >> "$LOGFILE"
echo "--- MEMORY ---" >> "$LOGFILE"
free -h >> "$LOGFILE"

# --- CPU ---
echo "" >> "$LOGFILE"
echo "--- CPU ---" >> "$LOGFILE"
uptime >> "$LOGFILE"

# --- NETWORK ---
echo "" >> "$LOGFILE"
echo "--- NETWORK ---" >> "$LOGFILE"
ping -c 1 8.8.8.8 >> "$LOGFILE" 2>&1

# --- LAST 5 ERRORS ---
echo "" >> "$LOGFILE"
echo "--- LAST 5 ERRORS ---" >> "$LOGFILE"
journalctl -p err --since "1 hour ago" --no-pager 2>/dev/null | tail -n 5 >> "$LOGFILE"

# --- DAY 4: NTP / TIME CHECK ---
echo "" >> "$LOGFILE"
echo "--- NTP / TIME ---" >> "$LOGFILE"
date >> "$LOGFILE"
timedatectl | grep -E "System clock synchronized|NTP service|Time zone" >> "$LOGFILE"
chronyc tracking 2>/dev/null | grep -E "Reference ID|Stratum|System time|Last offset|Root delay" >> "$LOGFILE"

# --- DAY 5 + DAY 6: DOCKER CHECK ---
echo "" >> "$LOGFILE"
echo "--- DOCKER ---" >> "$LOGFILE"
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker: not installed" >> "$LOGFILE"
else
  echo "$(docker --version 2>/dev/null)" >> "$LOGFILE"
  RUNNING=$(docker ps -q 2>/dev/null | wc -l)
  TOTAL=$(docker ps -a -q 2>/dev/null | wc -l)
  echo "Containers running: $RUNNING" >> "$LOGFILE"
  echo "Containers total: $TOTAL" >> "$LOGFILE"
  if [ "$RUNNING" -eq 0 ] && [ "$TOTAL" -gt 0 ]; then
    echo "⚠️ ALARM: No containers running, but $TOTAL exist (all stopped)" >> "$LOGFILE"
  elif [ "$TOTAL" -eq 0 ]; then
    echo "ℹ️ INFO: No containers on this machine" >> "$LOGFILE"
  else
    echo "✅ OK: $RUNNING / $TOTAL containers running" >> "$LOGFILE"
  fi
fi

echo "" >> "$LOGFILE"
echo "Health check saved to $LOGFILE"
```

### `health-check-v3.sh` — Day 4 version (for history)

Same as v4, but WITHOUT the Docker section. Keep it as backup.

### `health-check-v2.sh` — Day 2 version (for history)

Same as v3, but WITHOUT the NTP section. Keep it as backup.

### `health-check.sh` — Day 1 version (for history)

Same as v2, but WITHOUT the disk alarm logic. Keep it as backup.

### Final crontab

```bash
crontab -l
# Should show:
*/30 * * * * /home/mighty/mighty-monitor/health-check-v4.sh
```

To set it (replaces all alarms — only do this if you have no other alarms):
```bash
printf '*/30 * * * * /home/mighty/mighty-monitor/health-check-v4.sh\n' | crontab -
crontab -l
```

### How to check the log (daily use)

```bash
# Last full run
tail -n 35 ~/mighty-monitor/logs/health.log

# Only NTP blocks, newest last
grep -A 10 "NTP / TIME" ~/mighty-monitor/logs/health.log | tail -n 11

# Only Docker blocks, newest last
grep -A 6 "DOCKER" ~/mighty-monitor/logs/health.log | tail -n 7

# Only Health Check titles (when did it run?)
grep "Health Check:" ~/mighty-monitor/logs/health.log | tail -n 10
```

---

## How to Put This on GitHub

GitHub is a website where you store code + documents, and anyone can see your work. Recruiters / seniors look at it as proof.

### Option A — GitHub Website (easiest, no git commands needed)

1. Go to github.com → Sign in (or create free account)
2. Click `+` (top right) → `New repository`
3. Repository name: `mighty-monitor`
4. Description: `Mini-UME monitor — Linux, Docker, NTP, cron. Built step-by-step while learning Linux.`
5. Make it `Public` (so people can see it)
6. Tick `Add a README file` — GitHub will create an empty `README.md`
7. Click `Create repository`
8. Open the `README.md` → Click pencil (Edit) → Delete everything → Paste THIS whole document → Click `Commit changes`
9. Click `Add file` → `Upload files` → Upload `health-check-v4.sh`, `health-check-v3.sh`, `health-check-v2.sh`, `health-check.sh`
10. Done. Your page is now at `github.com/YOUR-USERNAME/mighty-monitor`

### Option B — Git from Terminal (more professional, learn git)

```bash
cd ~
mkdir -p mighty-monitor-github
cd mighty-monitor-github
# Copy the files you want to publish
cp ~/mighty-monitor/health-check*.sh .
# Save this document as README.md in that folder (copy-paste from here)
# Then:
git init
git add README.md health-check*.sh
git commit -m "mighty-monitor: Day 1-6 complete — health, disk alarm, cron, NTP, Docker"
git branch -M main
git remote add origin https://github.com/YOUR-USERNAME/mighty-monitor.git
git push -u origin main
```

- `git init` = “make this folder a git repo”
- `git add` = “stage these files for saving”
- `git commit -m "..."` = “save a snapshot with this message”
- `git push` = “upload snapshot to GitHub”

Replace `YOUR-USERNAME` with your real GitHub username.

### What a good README looks like

This document IS your README. It already has:
- Title + what it does
- Table of Contents
- Every command explained
- Real outputs, not fake ones
- Mistakes + Fixes chapter — this is what makes you stand out
- Full scripts, copy-paste ready

Don't make it shorter for GitHub. Long + honest + explained beats short + perfect.

---

## What I Learned / Next Project

**What I learned building mighty-monitor:**
- Linux basics: `cd`, `ls`, `cat`, `grep`, `tail`, `chmod`, `cp`, pipes `|`, redirects `>>`, `2>/dev/null`
- Bash scripting: variables `$(...)`, `if / elif / else / fi`, `grep -E`, `awk`, `wc -l`
- Automation: `cron`, `crontab`, `*/30`, how to prove cron ran
- Time / NTP: `timedatectl`, `chrony`, `chronyc tracking`, `chronyc sources`, Stratum, Offset, Reach, master vs backup
- Docker: `docker --version`, `docker ps` vs `docker ps -a`, `docker run -d --name`, `docker stop/start/rm`, permission groups, `usermod -aG docker`
- Debugging: Reading errors, not panicking, checking `systemctl is-active`, `getent group`, `crontab -l` before assuming something is broken
- Monitoring mindset: Don't just report. **Judge** — OK / INFO / ALARM. And test all branches on purpose.

**Next project ideas (after GitHub page is live):**
- Project 2: Mini-UME with 2-3 real containers — e.g. a web server + database, with mighty-monitor watching them, and a script that auto-restarts a container if it stops.
- Or: Log alerter — a script that reads `health.log` and sends an alert when it sees `ALARM`.

**Final note:**
I built this while learning. It is not perfect. The double words, the old “v2” label, the Docker noise in errors — I left them in the story on purpose, and fixed them in the GitHub scripts. Mastery is not “I never make mistakes.” Mastery is “I can find, explain, and fix my mistakes.”

---

*Built on Ubuntu 26.04.1 LTS, VM, user `mighty`. Docker 29.1.3. Chrony for NTP. Cron every 30 minutes.*
*Day 1–6 completed Dec 2026. Document written for GitHub portfolio + long-term mastery.*

