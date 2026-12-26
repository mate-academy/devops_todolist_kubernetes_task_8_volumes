#!/bin/bash

set -e

echo "Applying namespace..."
kubectl apply -f .infrastructure/namespace.yml

echo "Applying ConfigMap and Secret..."
kubectl apply -f .infrastructure/configMap.yml
kubectl apply -f .infrastructure/secret.yml

echo "Applying PersistentVolume and PersistentVolumeClaim..."
kubectl apply -f .infrastructure/pv.yml
kubectl apply -f .infrastructure/pvc.yml

echo "Applying Deployment..."
kubectl apply -f .infrastructure/deployment.yml

echo "Applying HPA..."
kubectl apply -f .infrastructure/hpa.yml

echo "Waiting for deployment to be ready..."
kubectl wait --for=condition=Available deployment/todoapp -n mateapp --timeout=120s

echo "Deployment complete."
