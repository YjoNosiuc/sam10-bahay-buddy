#!/bin/bash
# Restore latest dump into scratch DB LibreChat_restore and compare document counts with the live DB.
source /opt/sam10/site.conf; export AWS_DEFAULT_REGION=$REGION
K=$(aws s3api list-objects-v2 --bucket $BUCKET --prefix backups/ --query 'sort_by(Contents,&LastModified)[-1].Key' --output text)
echo "Latest backup: $K"
aws s3 cp "s3://$BUCKET/$K" - --only-show-errors | docker exec -i chat-mongodb mongorestore --archive --gzip --drop --nsFrom 'LibreChat.*' --nsTo 'LibreChat_restore.*' 2>&1 | tail -3
for C in users conversations messages; do
  L=$(docker exec chat-mongodb mongosh --quiet LibreChat --eval "db.$C.countDocuments()")
  R=$(docker exec chat-mongodb mongosh --quiet LibreChat_restore --eval "db.$C.countDocuments()")
  echo "$C live=$L restored=$R $([ "$L" = "$R" ] && echo MATCH || echo 'DIFF (live changed since backup?)')"
done
