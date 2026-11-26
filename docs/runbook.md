# RUNBOOK: Disk full on the Bahay Buddy server
Owner: Yoj T. Cuison   Last tested: 20 Nov 2026   Takes: about 5 minutes   Ask: cuison.yoj@student.auf.edu.ph

## 1. WHAT THIS IS FOR
Freeing disk space when the disk alarm fires, before the app stops.

## 2. HOW YOU KNOW YOU NEED IT
Email "ALARM: sam10-disk-used-high" (DiskUsedPercent above 85 for one 5-minute period), or the Disk widget above 85 on dashboard SAM10-BahayBuddy.
Command that shows the problem: `df -h /`

## 3. WHAT IT AFFECTS
Nothing visible at first. At 100% the chat fails to save or answer, and the sam10-site-down and sam10-answers-failed alarms follow.

## 4. HOW TO DO IT
Run on the server (CloudShell, then SSM Run Command, or Session Manager).
Step 1: `df -h /`  -> you should see Use% above 85
Step 2: `du -xh --max-depth=2 /var | sort -rh | head`  -> you should see the biggest folder (for example /var/log/sam10)
Step 3: `ls -lh /var/log/sam10`  -> you should see the large file
Step 4: `rm -f /var/log/sam10/<the large file>`  (if Docker is the cause: `docker image prune -f` and `docker builder prune -f`; never delete volumes)
Step 5: `/opt/sam10/bin/metrics.sh`  -> you should see a new line "metrics disk=NN%" in /var/log/sam10/automation.log

## 5. HOW TO CHECK IT WORKED
- [ ] `df -h /` shows below 85%
- [ ] ask the test question "How much is the reservation fee for a house?" and get an answer mentioning 25,000
- [ ] an OK email arrives and no new alarms for 10 minutes

## 6. HOW TO UNDO IT
A deleted log cannot be undone, so delete only files you have identified. If the app misbehaves afterwards: `systemctl restart sam10` and wait about 90 seconds. If data is damaged, restore the latest dump from S3 `backups/` using `bin/restore-test.sh` as the guide.

## 7. GOTCHAS
- The first `df` right after deleting can still show the old value if a process holds the file open. Check with `lsof +L1`.
- Do not restart the stack just because the disk is high.
- At 100% and site down: `systemctl stop sam10`, free space, then `systemctl start sam10`.

## 8. CHANGE HISTORY
2026-11-20 - written and tested in the drill below. Added a 90-second wait after the self-heal bug.

## Drill record (20 November 2026, Manila time, UTC+8)
| Time | Event |
|---|---|
| 09:11:49 | Fault injected: 2.6 GB file in /var/log/sam10. Disk 72% to 93%. |
| 09:15:05 | Automation 1 reported disk 93%. |
| 09:16:28 | Alarm fired and emailed. Time to detect: 4 min 39 s. |
| 09:17:18 | Diagnosis with df and du. |
| 09:17:28 | File removed. Site stayed HTTP 200. Time to fix: about 1 min after the alarm (best case, operator watching). |
| 09:17:31 | Disk back to 72%. |
| 09:21:28 | Alarm back to OK. |
