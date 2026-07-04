# Workshop 1: Linux & SSH Bootcamp

20–30 students SSH into **one shared Raspberry Pi 4 (4GB, Raspberry Pi OS Bookworm)** at the same time and learn Linux together on a genuinely multi-user system. Watching `who` list thirty classmates on a $60 computer teaches the Unix model better than any slide.

## Prerequisites

- Laptop with an SSH client: macOS/Linux Terminal, or Windows PowerShell (`ssh` is built in on Win10+)
- Everyone on the same network as the Pi (campus Wi-Fi or a workshop router)
- No prior Linux experience needed

## Instructor Setup (before the session)

1. Flash Raspberry Pi OS Bookworm (Lite is fine), enable SSH, connect to the workshop network.
2. Run the provisioning script to create student accounts:

   ```bash
   sudo ./provision_workshop_users.sh
   ```

   See `provision_workshop_users.sh` in this folder for account naming, passwords, and resource limits. Use it **as-is** — it is the tested version.
3. Note the Pi's IP (`hostname -I`) and write it on the board.

> **⚠️ Load-test before the real session:** get ~10 people (or 10 terminal windows with sshpass) logged in simultaneously and running commands. A 4GB Pi handles 30 idle shells fine, but you want to catch sshd connection limits, network hiccups, or memory pressure *before* 30 students are staring at you.

## Workshop Flow (~90 min)

| Time | Segment |
|------|---------|
| 0–10 | Why the terminal? Demo: what "logging into another computer" means |
| 10–20 | Everyone connects: `ssh studentNN@<pi-ip>` — troubleshoot as a group |
| 20–40 | Navigation: `pwd`, `ls`, `cd`, `mkdir`, `cp`, `mv`, `rm`, tab completion, `man` |
| 40–55 | Files & editing: `cat`, `less`, `nano`; permissions: `chmod`, `ls -l` |
| 55–70 | The multi-user moment: `who`, `w`, `top`, `wall` — see everyone else on the Pi |
| 70–85 | Mini-challenge: scavenger hunt (find hidden files, decode a message with `base64 -d`, leave a file in a shared drop-box directory) |
| 85–90 | Wrap-up: this is exactly how you'll use Carya in Workshop 2 |

## Troubleshooting Quick Hits

- `Connection refused` → wrong IP or sshd down; `Permission denied` → typo in username/password.
- Windows users on old builds: install [Windows Terminal](https://aka.ms/terminal) or use PowerShell.
- If the Pi gets sluggish, hunt down fork bombs with `top` (it happens — make it a teaching moment about shared resources).
