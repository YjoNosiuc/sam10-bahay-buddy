#!/bin/bash
# Renders config from S3 content + secrets from SSM, then starts the stack. Key is never written to disk.
set -euo pipefail
cd /opt/sam10; source ./site.conf   # BUCKET, REGION, DOMAIN
export AWS_DEFAULT_REGION=$REGION
mkdir -p state
aws s3 cp "s3://$BUCKET/content/faq.md" state/faq.md --only-show-errors
cat config/system-prompt.txt state/faq.md > state/prompt.txt
python3 - <<'PY'
tpl=open('config/librechat.yaml.tpl').read()
p=open('state/prompt.txt').read().rstrip().split('\n')
open('deploy/librechat.yaml','w').write(tpl.replace('{{PROMPT}}','\n'.join('          '+l for l in p))+'\n')
PY
export GOOGLE_KEY=$(aws ssm get-parameter --name /sam10/gemini-api-key --with-decryption --query Parameter.Value --output text)
export DOMAIN
cd deploy && docker compose up -d
