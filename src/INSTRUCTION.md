## Validate the application
```
kubectl rollout status deployment/todoapp -n todoapp
kubectl get pods -n todoapp
```

## Validate ConfigMap files
```
kubectl exec -n todoapp deploy/todoapp -- ls -l /app/configs
kubectl exec -n todoapp deploy/todoapp -- cat /app/configs/PYTHONUNBUFFERED
```
Expected value: `1`.

## Validate Secret file
```
kubectl exec -n todoapp deploy/todoapp -- ls -l /app/secrets
kubectl exec -n todoapp deploy/todoapp -- sh -c 'test -s /app/secrets/SECRET_KEY && echo OK'
```
Expected result: `OK`.