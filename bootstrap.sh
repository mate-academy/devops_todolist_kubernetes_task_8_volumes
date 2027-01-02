#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

kubectl apply -f .infrastructure/namespace.yml
kubectl apply -f pv.yml -f pvc.yml
kubectl apply -f .infrastructure/confgiMap.yml -f .infrastructure/secret.yml
kubectl apply -f .infrastructure/clusterIp.yml -f .infrastructure/nodeport.yml
kubectl apply -f .infrastructure/deployment.yml -f .infrastructure/hpa.yml
kubectl rollout status -f .infrastructure/deployment.yml --timeout=180s
