#!/usr/bin/env bash
set -euo pipefail
umask 077

CONF="$HOME/.kube/lab7-deployer.conf"
NS="lab7"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

kubectl config use-context kind-acs730 >/dev/null
kubectl apply -f lab7/k8s/namespace.yaml
kubectl apply -f lab7/k8s/rbac.yaml

TOKEN="$(kubectl -n "$NS" create token lab7-deployer --duration=24h)"

mkdir -p "$HOME/.kube"
kubectl config view --minify --flatten --raw > "$CONF"
chmod 600 "$CONF"

KUBECONFIG="$CONF" kubectl config unset users >/dev/null
KUBECONFIG="$CONF" kubectl config set-credentials lab7-deployer --token="$TOKEN" >/dev/null
KUBECONFIG="$CONF" kubectl config set-context --current \
  --user=lab7-deployer --namespace="$NS" >/dev/null

unset TOKEN

export KUBECONFIG="$CONF"

echo "Can patch deployments:"
kubectl auth can-i patch deployments -n "$NS"

echo "Can delete deployments:"
kubectl auth can-i delete deployments -n "$NS" || true

echo "Can read secrets:"
kubectl auth can-i get secrets -n "$NS" || true

echo "Can create namespaces:"
kubectl auth can-i create namespaces || true

echo "Can delete nodes:"
kubectl auth can-i delete nodes || true

echo "===== SCOPED DEPLOYMENT ACCESS ====="
kubectl -n "$NS" get deployment acs730-lab4
