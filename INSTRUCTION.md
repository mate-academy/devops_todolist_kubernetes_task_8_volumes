# Volumes for the ToDo app

## Deploy

Run from the root of the repository:

```bash
bash bootstrap.sh
kubectl rollout status deployment/todoapp -n todoapp
```

## 1. Validate that the app is running

The pods should be `Running` and `1/1`:

```bash
kubectl get pods -n todoapp
```

Forward a port to the app:

```bash
kubectl port-forward service/todoapp-service 8080:80 -n todoapp
```

In another terminal, the expected output is `Health OK`:

```bash
curl http://localhost:8080/api/health
```

## 2. Validate the PersistentVolume

`pv-data` and `pvc-data` should be `Bound`:

```bash
kubectl get pv,pvc -n todoapp
```

The volume is mounted to `/app/data`:

```bash
kubectl exec deployment/todoapp -n todoapp -- ls -d /app/data
```

## 3. Validate the ConfigMap files

Show the keys of the ConfigMap:

```bash
kubectl describe configmap app-config -n todoapp
```

Print all mounted files in alphabetical order, with their values:

```bash
kubectl exec deployment/todoapp -n todoapp -- sh -c 'for f in /app/configs/*; do echo "$(basename $f)=$(cat $f)"; done'
```

Each key of the ConfigMap must be a separate file with the same value. The ConfigMap has only one key, so the full expected output is:

```
PYTHONUNBUFFERED=1
```