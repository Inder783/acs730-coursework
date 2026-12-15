#!/usr/bin/env bash
set -euo pipefail

export KUBECONFIG=/home/ec2-user/.kube/config

READY=$(kubectl -n acs730-final get deployment acs730-web \
  -o jsonpath='{.status.availableReplicas}')

READY=${READY:-0}

aws cloudwatch put-metric-data \
  --region us-east-1 \
  --namespace ACS730/FinalPractice \
  --metric-name AvailableReplicas \
  --dimensions Namespace=acs730-final,Deployment=acs730-web \
  --value "$READY" \
  --unit Count

echo "$(date -u) Published AvailableReplicas=$READY"
