#!/bin/bash
# Automation 2 (every 30 min): dump MongoDB to versioned S3 bucket. Old dumps expire via bucket lifecycle rule.
source /opt/sam10/site.conf; export AWS_DEFAULT_REGION=$REGION
K="backups/mongo-$(date -u +%Y%m%dT%H%M%SZ).archive.gz"
if docker exec chat-mongodb mongodump --db LibreChat --archive --gzip --quiet | aws s3 cp - "s3://$BUCKET/$K" --only-show-errors; then
  S=$(aws s3api head-object --bucket $BUCKET --key $K --query ContentLength --output text)
  echo "$(date -u +%FT%TZ) backup OK $K bytes=$S" >> /var/log/sam10/automation.log
else
  echo "$(date -u +%FT%TZ) backup FAILED" >> /var/log/sam10/automation.log; exit 1
fi
