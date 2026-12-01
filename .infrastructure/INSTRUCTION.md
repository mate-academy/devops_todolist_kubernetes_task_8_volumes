# INSTRUCTION.md

## Run the project

Apply all Kubernetes resources:

```bash
bash bootstrap.sh
```

## Check the deployment

Check that all resources are running:

```bash
kubectl get pods
kubectl get pv,pvc
kubectl get services
```

Check application logs:

```bash
kubectl logs <pod-name>
```

Check PV mount:

```bash
kubectl exec -it <pod-name> -- ls -la /app/data
```

Check ConfigMap files:

```bash
kubectl exec -it <pod-name> -- ls -la /app/configs
kubectl exec -it <pod-name> -- cat /app/configs/<file-name>
```

Check Secret files:

```bash
kubectl exec -it <pod-name> -- ls -la /app/secrets
kubectl exec -it <pod-name> -- cat /app/secrets/<file-name>
```

If the files are available in the correct directories, the volumes are mounted successfully.