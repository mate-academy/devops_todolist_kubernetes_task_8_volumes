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

The ConfigMap `app-config` has exactly one key, so the expected files in `/app/configs`, in order, are:

1. `PYTHONUNBUFFERED`

List the mounted files in order, one per line:

```bash
kubectl exec deployment/todoapp -n todoapp -- ls -1 /app/configs
```

Expected output:

```
PYTHONUNBUFFERED
```

Check the content of the file:

```bash
kubectl exec deployment/todoapp -n todoapp -- cat /app/configs/PYTHONUNBUFFERED
```

Expected output:

```
1
```

## 4. Validate the Secret file

The Secret `app-secret` has exactly one key, so the expected file in `/app/secrets` is `SECRET_KEY`:

```bash
kubectl exec deployment/todoapp -n todoapp -- ls -1 /app/secrets
```

Expected output:

```
SECRET_KEY
```

Check that the content of the file matches the value from the Secret, without printing it:

```bash
kubectl exec deployment/todoapp -n todoapp -- sh -c '[ "$(cat /app/secrets/SECRET_KEY)" = "$(printenv SECRET_KEY)" ] && echo "Secret content is correct" || echo "Secret content is wrong"'
```

Expected output:

```
Secret content is correct
```