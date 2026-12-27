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

Each key is a file. The expected file is `PYTHONUNBUFFERED` with the value `1`:

```bash
kubectl exec deployment/todoapp -n todoapp -- ls /app/configs
kubectl exec deployment/todoapp -n todoapp -- cat /app/configs/PYTHONUNBUFFERED
```

## 4. Validate the Secret file

The expected file is `SECRET_KEY`:

```bash
kubectl exec deployment/todoapp -n todoapp -- ls /app/secrets
```