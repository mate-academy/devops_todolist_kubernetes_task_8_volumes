# Deployment Instructions

## Prerequisites

- [kind](https://kind.sigs.k8s.io/) installed
- [kubectl](https://kubernetes.io/docs/tasks/tools/) installed
- Docker running

## Deploy to Kubernetes

Run the bootstrap script:
```bash
bash bootstrap.sh
```

Or manually step by step:
```bash
kind create cluster --config cluster.yml

kubectl apply -f .infrastructure/namespace.yml
kubectl apply -f .infrastructure/configMap.yml
kubectl apply -f .infrastructure/secret.yml
kubectl apply -f .infrastructure/pv.yml
kubectl apply -f .infrastructure/pvc.yml
kubectl apply -f .infrastructure/deployment.yml
kubectl apply -f .infrastructure/clusterIp.yml
kubectl apply -f .infrastructure/nodeport.yml
kubectl apply -f .infrastructure/hpa.yml
```

## Validate App is Running

Check pods are running:
```bash
kubectl get pods -n todoapp
```

Expected: all pods in `Running` status.

Access the app via port-forward:
```bash
kubectl port-forward -n todoapp service/todoapp-service 8080:80
```

Then open: http://localhost:8080

## Validate ConfigMap is Mounted as Files

Exec into a running pod:
```bash
kubectl exec -it -n todoapp deployment/todoapp -- sh
```

Check files in `/app/configs` and their order:
```bash
ls /app/configs
```

Expected output — files listed in this order:
```
PYTHONUNBUFFERED
```

Verify file content:
```bash
cat /app/configs/PYTHONUNBUFFERED
```

Expected: `1`

## Validate Secret is Mounted as a File

Inside the same pod shell:
```bash
ls /app/secrets
cat /app/secrets/SECRET_KEY
```

Expected: file `SECRET_KEY` exists with the decoded secret value.
