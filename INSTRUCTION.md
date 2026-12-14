# Validation Instructions

This document describes how to verify that the TodoApp is running correctly and that ConfigMap and Secret data are mounted inside the application container.

## 1. Verify that the application is running

Check the Deployment:

```bash
kubectl get deployment todoapp -n todoapp
```

Expected result:
- `READY` should show the desired number of replicas available.
- `AVAILABLE` should match the desired number of replicas.

Check the Pods:

```bash
kubectl get pods -n todoapp
```

Expected result:
- Pods should have status `Running`.
- The `READY` column should show `1/1` for each application Pod.

Check the application logs:

```bash
kubectl logs deployment/todoapp -n todoapp
```

To verify that the application responds to HTTP requests, forward the application port:

```bash
kubectl port-forward service/todoapp -n todoapp 8080:80
```
In another terminal, execute:

```bash
curl -i http://localhost:8080/api/health
```

Expected result: HTTP 200 OK.

## 2. Verify ConfigMap data is mounted as files

Check that the ConfigMap exists:

```bash
kubectl get configmap app-config -n todoapp
```

Inspect its contents:

```bash
kubectl describe configmap app-config -n todoapp
```

Get the name of an application Pod:

```bash
kubectl get pods -n todoapp
```

Inspect the mounted files:

```bash
kubectl exec -it <pod-name> -n todoapp -- ls -la /app/configs
```

Expected result:
- Files corresponding to the ConfigMap keys should be present inside `/app/configs`.
- Each ConfigMap key should be represented as a separate file.

Read a mounted ConfigMap file:

```bash
kubectl exec -it <pod-name> -n todoapp -- cat /app/configs/<key-name>
```

Replace `<key-name>` with an actual key from the ConfigMap.

### Verify ConfigMap data is mounted in the correct order

The ConfigMap `app-config` contains one key: `PYTHONUNBUFFERED`.

The expected mounted file is:

```text
/app/configs/
└── PYTHONUNBUFFERED
```

Run the following command to verify the file exists and contains the expected value:

```bash
kubectl exec <pod-name> -n todoapp -- sh -c '
if [ -f /app/configs/PYTHONUNBUFFERED ]; then
    echo "OK: PYTHONUNBUFFERED file exists"
else
    echo "ERROR: PYTHONUNBUFFERED file is missing"
    exit 1
fi

if [ "$(cat /app/configs/PYTHONUNBUFFERED)" = "1" ]; then
    echo "OK: PYTHONUNBUFFERED contains the expected value"
else
    echo "ERROR: PYTHONUNBUFFERED contains an unexpected value"
    exit 1
fi
'
```

Expected result:

```text
OK: PYTHONUNBUFFERED file exists
OK: PYTHONUNBUFFERED contains the expected value
```

The ConfigMap contains only one key, so there is no multi-file ordering to verify. Kubernetes creates one file per ConfigMap key.

Verify that the ConfigMap volume is mounted read-only:

```bash
kubectl exec <pod-name> -n todoapp -- sh -c 'touch /app/configs/test-file'
```

Expected result: The operation fails because the ConfigMap volume is read-only.

### Verify read-only access

```bash
kubectl exec -it <pod-name> -n todoapp -- sh -c 'touch /app/configs/test-file'
```

Expected result: The operation should fail because the ConfigMap volume is mounted read-only.

## 3. Verify Secret data is mounted as files

Check that the Secret exists:

```bash
kubectl get secret app-secret -n todoapp
```

Inspect its keys without displaying the secret values:

```bash
kubectl describe secret app-secret -n todoapp
```

Inspect the mounted files:

```bash
kubectl exec -it <pod-name> -n todoapp -- ls -la /app/secrets
```

Expected result:
- Files corresponding to the Secret keys should be present inside `/app/secrets`.
- Each Secret key should be represented as a separate file.

Verify that the expected Secret file exists:

```bash
kubectl exec -it <pod-name> -n todoapp -- test -f /app/secrets/SECRET_KEY && echo "Secret file exists"
```

### Verify read-only access

```bash
kubectl exec -it <pod-name> -n todoapp -- sh -c 'touch /app/secrets/test-file'
```

Expected result: The operation should fail because the Secret volume is mounted read-only.

**Security note:** Avoid printing Secret values in terminal output or screenshots. The existence of the mounted file is sufficient to validate the mount.
