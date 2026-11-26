#!/bin/bash
# First-boot installer (run by cloud-init as root). Expects /opt/sam10 extracted and /opt/sam10/site.conf containing BUCKET and REGION.
set -euxo pipefail
exec > >(tee -a /var/log/sam10-install.log) 2>&1
cd /opt/sam10; source ./site.conf
dnf install -y docker cronie jq
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
systemctl enable --now docker crond
# 2 GB swap so MongoDB + Node survive on a 2 GB instance
fallocate -l 2G /swapfile; chmod 600 /swapfile; mkswap /swapfile; swapon /swapfile; echo '/swapfile none swap sw 0 0' >> /etc/fstab
T=$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 300')
IP=$(curl -fsS -H "X-aws-ec2-metadata-token: $T" http://169.254.169.254/latest/meta-data/public-ipv4)
mkdir -p state; curl -fsS -H "X-aws-ec2-metadata-token: $T" http://169.254.169.254/latest/meta-data/instance-id > state/iid
echo "DOMAIN=${IP//./-}.sslip.io" >> site.conf; source ./site.conf
export AWS_DEFAULT_REGION=$REGION
aws s3 ls "s3://$BUCKET/content/faq.md" >/dev/null 2>&1 || aws s3 cp faq/faq.md "s3://$BUCKET/content/faq.md"
sed -e "s/@DOMAIN@/$DOMAIN/g" -e "s/@JWT@/$(openssl rand -hex 32)/" -e "s/@JWTR@/$(openssl rand -hex 32)/" \
    -e "s/@CK@/$(openssl rand -hex 32)/" -e "s/@CI@/$(openssl rand -hex 16)/" deploy/env.tpl > deploy/.env
chmod 600 deploy/.env
cp -r assets deploy/assets
mkdir -p deploy/{logs,uploads,images,data-node} /var/log/caddy /var/log/sam10
chown -R 1000:1000 deploy/logs deploy/uploads deploy/images deploy/data-node
cat > /etc/systemd/system/sam10.service <<'U'
[Unit]
Description=Bahay Buddy (LibreChat) stack
After=docker.service network-online.target
Requires=docker.service
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/opt/sam10/bin/start.sh
ExecStop=/usr/bin/docker compose -f /opt/sam10/deploy/docker-compose.yml down
TimeoutStartSec=600
[Install]
WantedBy=multi-user.target
U
cat > /etc/cron.d/sam10 <<'C'
*/5 * * * * root /opt/sam10/bin/metrics.sh
*/30 * * * * root /opt/sam10/bin/backup.sh
*/15 * * * * root /opt/sam10/bin/quality.py --probe >> /var/log/sam10/cron.log 2>&1
0 18 * * * root /opt/sam10/bin/quality.py >> /var/log/sam10/cron.log 2>&1
C
cat > /etc/logrotate.d/sam10 <<'L'
/var/log/sam10/*.log { weekly rotate 4 compress missingok notifempty copytruncate }
L
systemctl daemon-reload; systemctl enable --now sam10
echo INSTALL_DONE
