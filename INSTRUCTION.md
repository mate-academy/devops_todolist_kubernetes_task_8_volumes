## Validate the Application is Running

Check the Deployment and Pods:

```bash
kubectl get deployment -n mateapp todoapp
kubectl get pods -n mateapp -l app=todolist
```

Expected: Deployment `todoapp` is `Available`, and the pods are `Running` with `READY 1/1`.

Verify the app responds through the Service/port-forward:

```bash
kubectl port-forward -n mateapp deployment/todoapp 8080:8000
```

In another terminal:

```bash
curl -i http://localhost:8080/api/readiness/
```

Expected: HTTP `200 OK` with a readiness response (e.g. `{"status": "ready"}`).

You can also check the liveness endpoint:

```bash
curl -i http://localhost:8080/api/liveness/
```

Expected: HTTP `200 OK`.

## Validate Secret is Mounted as a File

List the mounted Secret files:

```bash
kubectl exec -n mateapp <pod-name> -- ls -la /app/secrets
```

Expected: the file `SECRET_KEY` is present in `/app/secrets`.

Check the file content matches the Secret value:

```bash
kubectl exec -n mateapp <pod-name> -- cat /app/secrets/SECRET_KEY
```

Compare it with the value in the Secret:

```bash
kubectl get secret -n mateapp todoapp-secret -o jsonpath='{.data.SECRET_KEY}' | base64 -d
```

Expected: the content of `/app/secrets/SECRET_KEY` inside the pod equals the decoded value from the Secret.
