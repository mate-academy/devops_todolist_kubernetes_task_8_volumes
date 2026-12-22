# Volumes for the ToDo app

## Deploy
Run from the root of the repository (Linux, macOS, WSL or Git Bash):
```bash
bash bootstrap.sh
```
It applies the namespace, ConfigMap, Secret, PersistentVolume, PersistentVolumeClaim and Deployment, all in the `mateapp` namespace.

## How to validate

### 1. App is running
```bash
kubectl get pods -n mateapp
kubectl get pv,pvc -n mateapp
```
The pod must be `1/1 Running` (about a minute after start). The PVC `todoapp-pvc` must be `Bound` to `todoapp-pv`.

### 2. ConfigMap data is mounted as files in the right order
The ConfigMap `app-config` is mounted read-only into `/app/configs`. Every key of `data` becomes a file with the same name. The expected sequence of files is the sequence of keys in the ConfigMap (Kubernetes returns keys in alphabetical order, and `ls` lists files in the same order):

| # | Expected file in `/app/configs` | Expected content |
|---|---|---|
| 1 | `PYTHONUNBUFFERED` | `1` |

List the files and check their order and content:
```bash
kubectl exec -n mateapp deployment/todoapp -- ls -1 /app/configs
kubectl exec -n mateapp deployment/todoapp -- cat /app/configs/PYTHONUNBUFFERED
```
Expected output of `ls -1`:
```text
PYTHONUNBUFFERED
```

Automatic check: compare the keys of the ConfigMap with the mounted files (run in bash, Git Bash or WSL). No output from `diff` means the files match the ConfigMap keys and have the same order:
```bash
diff \
  <(kubectl get configmap app-config -n mateapp -o go-template='{{range $k, $v := .data}}{{$k}}{{"\n"}}{{end}}') \
  <(kubectl exec -n mateapp deployment/todoapp -- ls -1 /app/configs) \
  && echo "OK: mounted files match the ConfigMap keys in the same order"
```

The mount is read-only:
```bash
kubectl exec -n mateapp deployment/todoapp -- touch /app/configs/test
```
Expected: `touch: cannot touch '/app/configs/test': Read-only file system`.

### 3. Secret data is mounted as a file
```bash
kubectl exec -n mateapp deployment/todoapp -- ls -la /app/secrets
kubectl exec -n mateapp deployment/todoapp -- cat /app/secrets/SECRET_KEY
```
Every key of the Secret `app-secret` is a file in `/app/secrets`. Expected: the value of `SECRET_KEY` from the Secret. The mount is read-only:
```bash
kubectl exec -n mateapp deployment/todoapp -- touch /app/secrets/test
```
Expected: `Read-only file system`.

### 4. Persistent volume
```bash
kubectl exec -n mateapp deployment/todoapp -- sh -c "echo hello > /app/data/test.txt && cat /app/data/test.txt"
```
Expected: `hello`. The file is stored on the PersistentVolume (`hostPath: /mnt/data`) mounted at `/app/data`.
