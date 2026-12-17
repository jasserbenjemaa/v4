---
title: 'Linux Administration Study Guide'
description: 'File types, filters, redirection, users and groups, permissions, sudo, services, processes, and archiving.'
slug: '/blog/linux-administration-study-guide'
date: '2026-11-16'
tags: ['Linux', 'DevOps', 'System Administration']
draft: false
---

These notes cover the core of day-to-day Linux administration. The demos were run on a CentOS 7/9 virtual machine (Vagrant).

## File types

Text files and directories are only two kinds of file. Your keyboard is a file, your mouse is a file, and the terminal (tty) session you type in is a file too. **Everything in Linux is a file**, but there are different types, and knowing which kind you are dealing with tells you which commands are appropriate.

### Reading the file type from `ls -l`

`ls -l` is the "long listing". The first character of each line is the file type. The colors you see in the terminal come from your client (for example Git Bash), not from Linux itself, so rely on this character instead.

| Symbol | Type             | What it is                                                                 |
| ------ | ---------------- | -------------------------------------------------------------------------- |
| `-`    | Regular file     | Text file or binary (compiled program). Use `file` to tell which.          |
| `d`    | Directory        | A folder.                                                                  |
| `l`    | Link (soft link) | A shortcut that points to another file.                                    |
| `c`    | Character device | Streams data character by character, e.g. keyboard, tty, rtc0 (in `/dev`). |
| `b`    | Block device     | Storage in blocks, e.g. a hard disk such as `/dev/sda`.                    |
| `s`    | Socket           | Used for inter-process communication and networking.                       |
| `p`    | Named pipe       | Used to pass data between processes.                                       |

### The `file` command

A leading `-` only says "regular file". To find out what is inside, run `file` with a path.

```bash
file anaconda-ks.cfg     # ASCII text            -> a text file
file /usr/bin/yum        # Python script         -> text, but it is a script
file /bin/pwd            # ELF 64-bit LSB executable, dynamically linked -> binary
file devopsdir           # directory
```

A binary such as `/bin/pwd` is a program that was written, compiled, and is now machine code. "64-bit" is its architecture and "dynamically linked" means it uses shared libraries.

### Device files in `/dev`

`/dev` holds device files. Keyboard and tty show `c`; the disk `sda` shows `b`. You will rarely operate on these directly, but it helps to recognize them.

### Creating nested directories with `mkdir -p`

```bash
mkdir /opt/dev/ops/devops/test      # error if /opt/dev does not exist
mkdir -p /opt/dev/ops/devops/test   # creates the whole chain, no error if it exists
```

Without `-p`, an already-existing directory produces a "File exists" error. With `-p`, the command is silent and safe to repeat.

### Links (shortcuts)

A soft link is like a desktop shortcut: it is not the original file, it points to it. It is useful when a file you use often lives many directories deep.

```bash
echo "some commands" > /opt/dev/ops/devops/test/commands.txt
cd ~
ln -s /opt/dev/ops/devops/test/commands.txt cmds    # ln -s TARGET LINKNAME
ls -l                  # cmds -> /opt/dev/ops/devops/test/commands.txt
cat cmds               # shows the original file's content
```

- **Dead link:** if the original is moved or deleted, the link shows as broken (highlighted or blinking). Put the file back at the same path and the link works again, with no other action.
- **Removing a link:** `rm cmds` or `unlink cmds`. Only the link is removed; the original file stays.
- Using absolute paths for the target makes links reliable.

### Sorting `ls` output

| Command   | Result                                                                    |
| --------- | ------------------------------------------------------------------------- |
| `ls -l`   | Long listing, alphabetical order.                                         |
| `ls -lt`  | Sorted by modification time, newest first.                                |
| `ls -ltr` | Reverse time order: newest file at the bottom. Great for big directories. |

### Example: configuration is just editing a text file

Changing the hostname shows the idea. The hostname lives in a plain ASCII file, so you edit it with vim, save, and the change is made.

```bash
vim /etc/hostname          # set to centos.devops.in
hostname                   # shows the active hostname
exit                       # log out (or Ctrl+D) and log back in to see it applied
ls -ltr /etc               # /etc/hostname is now the last (most recently changed) file
```

> **Tip:** `history` lists every command you have run. The history is per user: after `sudo -i`, `history` shows the root user's commands, not the vagrant user's.

## Filters

Being good at filtering and redirection is what makes you effective in Linux, and it is the foundation for shell scripting. Most administration comes down to: find the right file or line, then change it manually or by script.

### grep: search for text

```bash
grep firewall anaconda-ks.cfg        # lines containing 'firewall' (case sensitive)
grep -i firewall anaconda-ks.cfg     # -i  ignore case: Firewall, FIREWALL, firewall
grep -i firewall *                   # search all files in the current directory
grep -iR firewall *                  # -R  also go into sub-directories
grep -R SELINUX /etc/*               # find which config file contains a setting
grep -iv firewall anaconda-ks.cfg    # -v  invert: show lines that do NOT match
```

- Without `-R`, grep prints "Is a directory" for directories and does not descend into them.
- When grep searches several files, it prefixes each result with the file name.
- `grep firewall file` reads the file as **input redirection** (`grep firewall < file` is the same thing). It is implied, so you never need to type it.

> **Admin trick:** you do not need to memorize where a setting lives. If you know a setting called SELINUX exists somewhere in `/etc`, run `grep -R SELINUX /etc/*`, open the file it reports, and change the value (for example from permissive to disabled). SELinux changes take effect after a reboot.

### Reading files: cat, less, more

| Command     | Behavior                                                                                                                        |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `cat file`  | Dumps the whole file and exits.                                                                                                 |
| `less file` | A pager (looks like vim but is not an editor). Arrow keys to scroll, `/word` to search, `q` to quit. This is the preferred one. |
| `more file` | Older pager. Press Enter to advance, shows a percentage, `q` to quit. No arrow-key scrolling.                                   |

### head and tail

```bash
head file         # first 10 lines
head -2 file      # first 2 lines (any number)
tail file         # last 10 lines
tail -20 file     # last 20 lines
tail -f file      # follow: keep running and print new lines as they are added (Ctrl+C to stop)
```

`tail -f` is the key tool for watching log files. Open one session running `tail -f` on the log and trigger the event in another session.

#### Log files

- System and service logs live in `/var/log`.
- On Red Hat and CentOS the main system log is `/var/log/messages`; `yum.log` records package actions.
- Demo: run `tail -f /var/log/messages`, then SSH into the machine from a second terminal. The login event appears live in the first terminal.
- **Troubleshooting method:** errors appear in a service's log. Keep `tail -f` running in one session while you reproduce the problem or restart the service in another, then narrow down the cause.

### cut: pick columns by delimiter

`/etc/passwd` is neatly organized into rows and colon-separated columns, so `cut` can extract any column.

```bash
cut -d: -f1 /etc/passwd     # -d delimiter ':'  -f field 1  -> usernames
cut -d: -f3 /etc/passwd     # field 3 -> user IDs
cut -d: -f4 /etc/passwd     # field 4 -> group IDs
```

`cut` only works well when the file has a consistent delimiter.

### awk: smarter column filtering

`awk` handles irregular spacing and supports regular expressions and advanced filtering. The same task as `cut`:

```bash
awk -F':' '{print $1}' /etc/passwd     # -F sets the separator, $1 = first column
```

### Search and replace

#### In vim (single file)

```text
:%s/coronavirus/covid-19/      " replace first match on each line
:%s/coronavirus/covid-19/g     " g = global: replace every match on every line
:%s/covid-19//g                " replace with nothing = delete the text
u                              " undo
```

#### With sed (one or many files, no editor)

```bash
sed 's/coronavirus/covid19/g' file      # prints the result; file is NOT changed
sed -i 's/coronavirus/covid19/g' file   # -i edits the file in place
sed -i 's/covid19//g' *.txt             # many files at once
```

- Without `g`, only the first match on each line is replaced.
- Without `-i`, sed just previews on screen, which is a safe way to check your change first.
- Handy for changing a setting across many files without opening each one.

## Redirection and pipes

By default, a command's **standard output** goes to the screen. Redirection lets you send it somewhere else. Programs running in the background do this constantly, and the files they write are what we call **log files**.

### The three streams

| Stream                   | Number | Default         | Redirect with                  |
| ------------------------ | ------ | --------------- | ------------------------------ |
| Standard input (stdin)   | 0      | Keyboard / file | `<`                            |
| Standard output (stdout) | 1      | Screen          | `>` or `>>` (`1>` is the same) |
| Standard error (stderr)  | 2      | Screen          | `2>` or `2>>`                  |
| Both stdout and stderr   | -      | Screen          | `&>` (or `> file 2>&1`)        |

### Redirecting standard output

```bash
uptime > /tmp/sysinfo.txt      # > creates the file, or OVERWRITES it if it exists
ls >> /tmp/sysinfo.txt         # >> APPENDS to the end of the file
```

A small system report like this is a very common pattern in Bash scripts:

```bash
date   >  /tmp/sysinfo.txt      # first one overwrites, starting fresh
echo "#####" >> /tmp/sysinfo.txt
uptime >> /tmp/sysinfo.txt      # how long the system has been up
echo "#####" >> /tmp/sysinfo.txt
free -m >> /tmp/sysinfo.txt     # memory (RAM and swap) in MB
echo "#####" >> /tmp/sysinfo.txt
df -h  >> /tmp/sysinfo.txt      # disk usage per partition, human readable
```

- `echo` prints text (or sends it to a file when redirected).
- `free -m` shows RAM (physical memory) and swap (virtual memory); `df -h` shows disk partition usage and mount points.

### /dev/null: the black hole

`/dev/null` is a special file that discards everything written to it, and gives back nothing when read.

```bash
yum install vim -y > /dev/null      # run it, hide all normal output
cat /dev/null > /tmp/sysinfo.txt    # empty a file (redirect "nothing" over its content)
```

### Redirecting errors

```bash
free -m > /dev/null            # no output shown
freeeee -m > /dev/null         # still shows 'command not found': errors are a different stream
freeeee -m 2> /tmp/error.log   # stderr to a file
cat /tmp/error.log             # the error message is stored here
free -m &> /tmp/all.log        # both normal output and errors go to one file
```

A typical use in scripts is to run a job in the background and send both its output and its errors to a log file to review later.

### Pipes: the output of one command becomes the input of the next

The pipe symbol `|` feeds the left command's output into the right command's input.

```bash
wc -l /etc/passwd              # count lines in a file (input from a file)
ls /etc | wc -l                # count how many entries are in /etc
ls /etc | grep host            # files whose names contain 'host'
tail -20 /var/log/messages | grep vagrant   # search only the last 20 lines
free -m | grep Mem             # show only the RAM line (skip header and swap)
ls -l | tail                   # last 10 entries of a listing
```

You can chain any commands as long as it makes sense. Piping and filtering are used heavily in scripting.

### Finding files by name

| Command                   | How it works                                                                                                                                                                    |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `find /etc -name "host*"` | Real-time search of the disk. Accurate but slow on large trees; avoid searching from `/`.                                                                                       |
| `locate host`             | Searches a prebuilt database, so it is very fast. Install `mlocate` first and run `updatedb` to refresh the database (new or deleted files do not show correctly until you do). |

## Users and groups

Users and groups control access to files, programs, and processes. Every file is owned by a user and a group. Every user has a unique **UID** and every group a **GID**.

### Where the information is stored

| File          | Contents                                                   |
| ------------- | ---------------------------------------------------------- |
| `/etc/passwd` | One line per user (7 fields, see below).                   |
| `/etc/shadow` | Encrypted passwords, password expiry and related details.  |
| `/etc/group`  | One line per group: group name, GID, and the member users. |

### The seven fields of `/etc/passwd`

```text
vagrant:x:1000:1000:comment:/home/vagrant:/bin/bash
```

| #   | Field    | Example         | Meaning                                                                |
| --- | -------- | --------------- | ---------------------------------------------------------------------- |
| 1   | Username | `vagrant`       | Login name.                                                            |
| 2   | Password | `x`             | Placeholder meaning the real (encrypted) password is in `/etc/shadow`. |
| 3   | UID      | `1000`          | User ID.                                                               |
| 4   | GID      | `1000`          | Primary group ID.                                                      |
| 5   | Comment  | `...`           | Free text, e.g. full name.                                             |
| 6   | Home dir | `/home/vagrant` | The user's home directory.                                             |
| 7   | Shell    | `/bin/bash`     | Login shell (`nologin` means no interactive login).                    |

### Three kinds of users

| Type                                         | UID / GID                | Home                            | Shell                              |
| -------------------------------------------- | ------------------------ | ------------------------------- | ---------------------------------- |
| Root (superuser)                             | 0 / 0                    | `/root`                         | `/bin/bash`                        |
| Regular user (vagrant, you...)               | 1000 and above (default) | `/home/<name>`                  | `/bin/bash`                        |
| Service / system user (ftp, sshd, apache...) | 1 to 999                 | Often `/var` or `/etc`, or none | `/sbin/nologin` (or `/sbin/false`) |

Service users exist to run background processes. They have no usable shell, so even if someone gets hold of one, they cannot open a shell with it. More of these appear as you install software such as a web server or a database.

In `/etc/group`, a line like `vagrant:x:1000:vagrant` is: group name, password placeholder, GID, then the members. When a user is created, a **primary group with the same name** is created too.

### Inspecting users

```bash
id vagrant                  # UID, GID and every group the user belongs to (e.g. vagrant, wheel)
grep vagrant /etc/passwd    # the user's line
grep vagrant /etc/group     # the group's line
last                        # history of logins
who                         # who is logged in now
whoami                      # your current user
lsof -u ansible             # all files currently open by a user (install with: yum install lsof -y)
```

Before deleting a user or doing serious user work, `lsof -u` shows what that user has open and whether they are active.

### Creating users and groups

```bash
useradd ansible             # also creates a primary group 'ansible' and /home/ansible
useradd jenkins
useradd aws
tail -4 /etc/passwd         # see the new lines
groupadd devops             # new group
```

### Adding users to a group

There are two ways.

```bash
# 1) usermod: -a append, -G supplementary (secondary) group
usermod -aG devops ansible
id ansible                  # now shows group devops

# 2) edit /etc/group directly and list users, comma separated
vim /etc/group
devops:x:1001:ansible,jenkins,aws
```

> **Careful:** `-G` (capital) is the supplementary group. A lowercase `-g` changes the **primary** group. Always include `-a` with `-G`, or the user is removed from their other supplementary groups.

### Passwords and switching users

```bash
passwd ansible              # set or reset a password (root can reset anyone's)
su - ansible                # switch user; root is NOT asked for a password
                            # a normal user switching to another user must know that user's password
exit                        # return to the previous user
```

New accounts have no password, so nobody can log into them until one is set. `su -` (with the dash) also loads the target user's environment and home directory.

### Deleting users and groups

```bash
userdel aws                 # removes the user; home dir and mail spool remain
userdel -r jenkins          # -r also removes the home directory and mail spool
groupdel devops             # remove a group
rm -rf /home/aws            # manual cleanup of a leftover home dir
```

## File permissions

Every file has an **owner (user)** and a **group**. Permissions are then set separately for the owner, the group, and everyone else ("others").

### Reading a permission string

```text
-rw-------. 1 root root 1234 Nov 15 10:00 anaconda-ks.cfg
drwxr-xr-x. 2 root root   45 Nov 15 10:00 devops

 d   rwx   r-x   r-x
 |    |     |     |
 |    |     |     +-- others (everyone else)
 |    |     +-------- group (root group)
 |    +-------------- user / owner (root)
 +------------------- file type
```

| Letter        | On a file                  | On a directory                         |
| ------------- | -------------------------- | -------------------------------------- |
| `r` (read)    | View the contents          | List the contents (`ls`)               |
| `w` (write)   | Modify the file            | Create, rename and delete files inside |
| `x` (execute) | Run it as a program/script | Enter it (`cd`)                        |
| `-`           | That permission is missing | That permission is missing             |

- `anaconda-ks.cfg` (`rw-------`): only root can read and write. Group and others have nothing.
- `devops` directory (`rwxr-xr-x`): root has full access; group and others can list it and `cd` into it.
- For a **link**, the permissions you see belong to the link itself, not to the file it points to.

### Changing ownership with `chown`

```bash
chown ansible:devops /opt/devopsdir      # user:group  (a dot also works: ansible.devops)
chown -R ansible:devops /opt/devopsdir   # -R recursive: everything inside too
```

> **Be careful with `-R`.** It changes every file and directory underneath. With hundreds of files, the original ownership is hard to restore. Use it only when you truly mean it.

### Changing permissions with `chmod` (symbolic method)

Who: `u` user/owner, `g` group, `o` others, `a` all. Action: `+` add, `-` remove, `=` set exactly. Permission: `r`, `w`, `x`.

```bash
chmod o-x /opt/devopsdir     # others can no longer cd into it
chmod o-r /opt/devopsdir     # others can no longer list it
chmod g+w /opt/devopsdir     # group gains write
```

### Changing permissions with `chmod` (numeric method)

Each permission has a value: **r = 4, w = 2, x = 1**. Add them up for each of the three categories, and write three digits in the order owner, group, others.

| Digit | Permissions | Calculation   |
| ----- | ----------- | ------------- |
| 7     | `rwx`       | 4 + 2 + 1     |
| 6     | `rw-`       | 4 + 2         |
| 5     | `r-x`       | 4 + 1         |
| 4     | `r--`       | 4             |
| 0     | `---`       | no permission |

```bash
chmod 640 file              # owner rw-, group r--, others ---
chmod 770 /opt/webdata      # owner rwx, group rwx, others none
chmod -R 750 /opt/webdata   # owner rwx, group r-x, others none, recursively
```

| Mode  | Meaning     | Typical use                              |
| ----- | ----------- | ---------------------------------------- |
| `755` | `rwxr-xr-x` | Programs, public directories             |
| `644` | `rw-r--r--` | Ordinary readable files                  |
| `640` | `rw-r-----` | Files the group may read, others may not |
| `700` | `rwx------` | Private to the owner                     |
| `770` | `rwxrwx---` | Shared by owner and group only           |

The numeric method is the quick way to set user, group and others in one step. The symbolic method is better for small adjustments. Use whichever you are comfortable with.

### Worked example: a shared directory for the devops group

```bash
mkdir /opt/devopsdir
groupadd devops
useradd ansible; useradd jenkins; useradd aws; useradd miles
vim /etc/group                      # devops:x:1001:aws,ansible,jenkins  (miles NOT added)
chown ansible:devops /opt/devopsdir
chmod o-x,o-r /opt/devopsdir        # others: no access
chmod g+w /opt/devopsdir            # group: full access  -> rwxrwx---
```

| User      | Relationship           | Result                                              |
| --------- | ---------------------- | --------------------------------------------------- |
| `ansible` | Owner                  | Full access                                         |
| `aws`     | Member of group devops | `ls`, `cd` and `touch` all work                     |
| `miles`   | Others                 | Permission denied for `ls`, `cd` and creating files |

Ownership and mode bits work together: the system first works out whether you are the owner, in the group, or an outsider, then applies the matching set of permissions.

## Sudo

`sudo` works like a power of attorney: it lets a normal user execute commands, or switch to root, on root's behalf. Many servers have no root password at all, so sudo is the normal route to root.

### Everyday use

```bash
sudo yum install git      # run a single command as root
sudo -i                   # switch to a root shell
yum install git           # without sudo, a normal user gets an error
useradd test12            # same: needs root
```

The vagrant user can do this because it has sudo privileges. A new user such as `ansible` cannot:

```text
$ sudo useradd test12
[sudo] password for ansible:
ansible is not in the sudoers file.  This incident will be reported.
```

> **Note:** sudo asks for the **user's own** password, not root's.

### Granting sudo with `visudo`

`/etc/sudoers` controls who may use sudo. It is read-only even for root, on purpose, so never open it with vim directly. Use `visudo`, which opens it for editing and **checks the syntax** when you save.

```text
visudo
# find the line for root, copy it, and change the username:
root     ALL=(ALL)       ALL
ansible  ALL=(ALL)       ALL
```

Now `ansible` can run `sudo -i`, but it is asked for its own password each time. To skip that prompt (needed when scripts run unattended):

```text
ansible  ALL=(ALL)       NOPASSWD: ALL
```

- Do not edit the existing root line; add a new line.
- If you save a syntax error, visudo reports the line number and offers options. Press `e` to go back and fix it.
- A broken sudoers file means sudo stops working, and with no root password you can be locked out of admin access.

### The safer way: `/etc/sudoers.d/`

Instead of editing the main file, create your own small file in `/etc/sudoers.d/` (there is already one for vagrant).

```text
vim /etc/sudoers.d/devops
%devops  ALL=(ALL)       ALL         # '%' means a GROUP
```

- `%devops` grants sudo to every member of the group devops. Without `%`, the name is a single user.
- A mistake here only affects your own file, not the main sudoers file.
- sudoers supports many more options, such as allowing a user only specific commands.

## Services

A service is a set of background processes, such as the web server `httpd`. Installing the package creates the service, and `systemctl` manages it.

```bash
yum install httpd          # installs the package, which also creates the 'httpd' service
systemctl status httpd     # inactive (dead) right after install
systemctl start httpd      # now active, with process IDs listed
```

### Commands

| Command                      | What it does                                                          |
| ---------------------------- | --------------------------------------------------------------------- |
| `systemctl status <svc>`     | Detailed state, recent log lines, process IDs.                        |
| `systemctl start <svc>`      | Start now.                                                            |
| `systemctl stop <svc>`       | Stop now.                                                             |
| `systemctl restart <svc>`    | Stop then start. Use after a configuration change so it takes effect. |
| `systemctl reload <svc>`     | Re-read the configuration without restarting the service.             |
| `systemctl enable <svc>`     | Start automatically at boot.                                          |
| `systemctl is-active <svc>`  | Prints active or inactive. Good for quick checks and scripts.         |
| `systemctl is-enabled <svc>` | Prints whether it will start at boot.                                 |

### Start is not the same as enable

`start` runs the service **now**. After a reboot it will not come back unless it is **enabled**. The demo proves it: `httpd` was active, the VM was rebooted, and `status` showed inactive.

```bash
systemctl enable httpd      # start at boot
systemctl start httpd       # and start it right now (enable alone does not start it)
systemctl is-enabled httpd
```

The `ssh` service is a good example of why this matters: if `sshd` is stopped, you cannot SSH in.

### How systemctl knows what to run

Each service has a unit (configuration) file, created automatically when you install it from a package, for example `httpd.service`. When you run `systemctl start httpd`, it reads this file, finds the `ExecStart` line (the binary and options to run), and executes it. Stopping works in a similar way. If you install software from a downloaded tarball, no unit file exists, but you can write your own.

## Processes

Whenever a program or service runs, it runs as one or more **processes** (also called tasks), each with a unique **PID** (process ID).

### top: live view

`top` is like the Windows Task Manager. It refreshes continuously and sorts processes by CPU and RAM use. Press `q` to quit.

- **Header line:** how long the system has been up, the number of users logged in, and the **load average**.
- **Load average:** three numbers for the last 1, 5 and 15 minutes. It reflects processes waiting for the CPU; when CPU utilization is saturated, the load average climbs.
- **Tasks:** total, running, sleeping, stopped, zombie (e.g. 117 total, 1 running, 116 sleeping, 0 zombie). Most are sleeping, and that is normal.
- **Columns:** PID, USER, state (`S` = sleeping), CPU %, memory %, command name.
- Memory totals are easier to read with `free -m`.

### ps: a snapshot

| Command  | Shows                                                                                  |
| -------- | -------------------------------------------------------------------------------------- |
| `ps aux` | All processes with CPU and memory use, sorted by PID. Prints once and exits.           |
| `ps -ef` | All processes with the **PPID** (parent process ID) instead of CPU and memory columns. |

- **PID 1** is the first process: `systemd` on modern systems, `init` on older ones. It starts and looks after many others.
- Names in square brackets, like `[kthreadd]`, are **kernel threads**.
- After `systemctl start httpd` you will see several `httpd` processes.

### Parent and child processes

In `ps -ef`, the PPID column says which process started this one. In the demo, the first httpd had PID 1420 and PPID 1 (started by systemd), and the other httpd processes (1421 and so on) all had PPID 1420. So 1420 is the **parent** that started (forked) the others, its **children**.

### Stopping processes with `kill`

Without systemctl, you stop a process with `kill`. First find the PID:

```bash
ps -ef | grep httpd                 # also shows the grep command itself
ps -ef | grep httpd | grep -v grep  # -v hides lines containing 'grep'
kill 1420                           # polite request (SIGTERM): please close down
```

- Plain `kill <PID>` asks the process to shut down cleanly. A parent closes its children first, then itself. Always try this first.
- `kill -9 <PID>` is the **forced** kill. The process gets no chance to clean up.

### Orphans and zombies

| Type   | What it is                                                                                  | How to spot it                        | Handling                                                                                                 |
| ------ | ------------------------------------------------------------------------------------------- | ------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| Orphan | A child whose parent died (e.g. after `kill -9` on the parent). Adopted by PID 1 (systemd). | `ps -ef`: PPID is now 1               | Still uses resources. Modern systems usually clean them up; otherwise kill them.                         |
| Zombie | A finished process whose entry is still in the process table.                               | State `Z` in `ps aux`, count in `top` | Uses no resources but can cause problems. A reboot clears it; there are other ways to refresh the table. |

### Kill many processes at once

Chain filters: list processes, keep the matching ones, extract the PID column, and pass them all to `kill -9`.

```bash
ps -ef | grep httpd | grep -v grep | awk '{print $2}' | xargs kill -9
```

- `awk '{print $2}'` prints the second column (the PID).
- `xargs` turns the list of PIDs from the pipe into arguments for `kill -9`.

> **Safety:** when you use `-9`, always filter first so you only hit the intended processes.

## Archiving

Archiving is used for backups (and restoring them), for opening archives that arrive from the internet, and for packing up old logs so they can be moved away and the disk space freed. The two common tools are `tar` and `zip`.

### tar

```bash
cd /var/log
tar -czvf jenkins_061220.tar.gz jenkins     # create a compressed archive of the 'jenkins' dir
ls -ltr                                     # the tarball is there
file jenkins_061220.tar.gz                  # gzip compressed data

mv jenkins_061220.tar.gz /tmp ; cd /tmp
tar -xzvf jenkins_061220.tar.gz             # extract into the current directory
tar -xzvf jenkins_061220.tar.gz -C /opt     # -C (capital) extract into another directory
```

| Option    | Meaning                                              |
| --------- | ---------------------------------------------------- |
| `c`       | Create an archive.                                   |
| `x`       | Extract an archive.                                  |
| `z`       | Compress or decompress with gzip (gives `.tar.gz`).  |
| `v`       | Verbose: print each file.                            |
| `f`       | The next argument is the archive file name.          |
| `-C dir`  | Extract to this directory.                           |
| `j` / `J` | Use bzip2 / xz compression instead of gzip.          |
| `a`       | Choose compression automatically from the extension. |
| `d`       | Compare an archive against the file system.          |

A `.tar.gz` file is called a **tarball**. Adding a date to the name helps keep backups organized. tar is the traditional Linux archiver and is very feature-rich.

### zip and unzip

Simpler to use. Install them first if they are missing:

```bash
yum install zip unzip -y
zip -r jenkins_061220.zip jenkins     # -r needed for directories
mv jenkins_061220.zip /opt ; cd /opt
rm -rf jenkins                        # remove the existing dir so it is not overwritten
unzip jenkins_061220.zip              # extract
```

|                       | tar                         | zip                              |
| --------------------- | --------------------------- | -------------------------------- |
| Create                | `tar -czvf name.tar.gz dir` | `zip -r name.zip dir`            |
| Extract               | `tar -xzvf name.tar.gz`     | `unzip name.zip`                 |
| Installed by default? | Yes                         | May need `yum install zip unzip` |
| Compression choices   | gzip, bzip2, xz             | zip                              |
