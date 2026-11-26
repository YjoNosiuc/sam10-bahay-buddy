# Bahay Buddy: SAM10 final project

A real estate FAQ assistant for a fictional developer (Santa Lucia Homes), made by reskinning
[LibreChat](https://github.com/danny-avila/LibreChat) (MIT licence, author Danny Avila and contributors) and running it on AWS.

Author: Yoj T. Cuison (17-0413-982), BSIT 4A, Angeles University Foundation. Working alone.
Live system: https://13-214-132-150.sslip.io (registration closed; test login is sent to the instructor by email).

## Website
The project website is in `docs/` (`docs/index.html`, images in `docs/img`). To publish on GitHub Pages: repository Settings, Pages, deploy from branch `main`, folder `/docs`.
To embed the video, open `docs/index.html` and set `VIDEO_URL` (the YouTube embed link) and `VIDEO_PAGE` near the bottom of the file.

## Layout
- `install.sh`, `bin/start.sh`: first-boot install and start. Secrets are read from SSM Parameter Store at start; none are stored here.
- `deploy/`: docker-compose (app, MongoDB, Caddy), Caddyfile, `env.tpl` with `@PLACEHOLDER@` values filled at install time.
- `config/`: `librechat.yaml.tpl` (reskin, locked assistant) and `system-prompt.txt`.
- `faq/faq.md`: the invented FAQ. All data is invented.
- `assets/logo.svg`: logo.
- `bin/metrics.sh`: Automation 1, metrics and self-heal, every 5 minutes (cron).
- `bin/backup.sh`, `bin/restore-test.sh`: Automation 2, MongoDB dump to S3 every 30 minutes, and the restore test.
- `bin/quality.py`, `tests/cases.txt`: quality test (daily) and probe (every 15 minutes).
- `docs/runbook.md`: disk-full runbook with the drill record.

## How to deploy
1. Launch an Amazon Linux 2023 EC2 instance (t3.small) with an instance role allowing: the project S3 bucket, SSM parameters under `/sam10/`, CloudWatch PutMetricData and Session Manager. Open ports 80 and 443 only.
2. Create an S3 bucket (versioning on, encryption on, public access blocked) and an SSM SecureString `/sam10/gemini-api-key` containing your own model key.
3. Upload this repository as a tarball to `s3://<bucket>/bundle/sam10.tgz`, extract it to `/opt/sam10`, write `/opt/sam10/site.conf` with `BUCKET=` and `REGION=`, and run `install.sh` as root.
4. `install.sh` installs Docker, creates the systemd unit and `/etc/cron.d/sam10`. Check `https://<domain>/health`.

## Secrets
The model API key exists only in SSM Parameter Store. No passwords, keys or tokens are in this repository or its history.

## Contribution log (single author)
The project was compressed into days instead of the five weeks in the brief; dates are approximate and taken from my own working notes.
- Week 1 equivalent, 19 Nov 2026: chose LibreChat, credited it, reskinned (name, logo, FAQ, locked assistant), deployed on EC2 with HTTPS, S3 content, SSM key.
- 20 Nov 2026: CloudWatch metrics, dashboard, 7 alarms, SNS email, backups and one restore, security checks, two automations, quality test, disk-full drill and runbook. Found and fixed two bugs in my own automation.
- 26 Nov 2026: rebuilt the website to the brief's structure, wrote system card, declaration, and packaged this repository.

## AI tool declaration
Claude (Anthropic) assisted with the scripts, tests, documents and website. I checked its output by running every command and test on my own system and comparing logs with CloudWatch. Commits made with its help carry a Co-Authored-By line.
