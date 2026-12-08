# Deploy and validate the volume mounts

## Prerequisites and deployment

Install `kubectl` and use a running Kubernetes cluster with a working container
runtime. Check the target with `kubectl config current-context`. For the supplied
local kind configuration, start Docker and create the cluster:

```sh
kind create cluster --config cluster.yml
```

The existing HPA needs Metrics Server to autoscale. Without it, the application
can run at its minimum replica count, but the HPA will report unavailable metrics.

Deploy from the repository root (the script can also be called from elsewhere):

```sh
./bootstrap.sh
```

The script applies the namespace first, then storage, configuration, services,
Deployment and HPA. It waits for the claim to bind and the Deployment to become
ready. Re-running it updates the same resources.

## Check the application and storage

```sh
kubectl get pv todoapp-data
kubectl -n todoapp get pvc todoapp-data
kubectl -n todoapp get pods -l app=todoapp
kubectl -n todoapp rollout status deployment/todoapp --timeout=300s
kubectl -n todoapp port-forward service/todoapp-service 8080:80
```

Both the PV and PVC should show `Bound`; pods should show `Running` and `1/1`
ready. The readiness endpoint intentionally returns HTTP 500 for the first
30 seconds after app startup. Leave port forwarding running and use another
terminal:

```sh
curl --fail http://localhost:8080/api/health
curl --fail http://localhost:8080/api/ready
```

Expect `Health OK` and `Readiness OK`. Open <http://localhost:8080/> to use the
application. The supplied kind configuration also exposes the NodePort service
at <http://localhost:30007/>.

## Check ConfigMap and Secret files

Select a running pod:

```sh
POD=$(kubectl -n todoapp get pods -l app=todoapp -o jsonpath='{.items[0].metadata.name}')
kubectl -n todoapp exec "$POD" -- ls -l /app/configs /app/secrets
kubectl -n todoapp exec "$POD" -- cat /app/configs/PYTHONUNBUFFERED
```

The ConfigMap key maps to `/app/configs/PYTHONUNBUFFERED`, containing `1`.
The Secret key maps to `/app/secrets/SECRET_KEY`, containing the decoded value.
Kubernetes maps each key to its filename; file listing order has no semantic
meaning. The existing environment variable references are also preserved.

With Python 3 installed locally, verify both files exactly match their resources
without printing the secret:

```sh
python3 - <<'PY'
import base64
import json
import subprocess

def kubectl(*args):
    return subprocess.check_output(["kubectl", "-n", "todoapp", *args])

pods = json.loads(kubectl("get", "pods", "-l", "app=todoapp", "-o", "json"))
pod = pods["items"][0]["metadata"]["name"]
for resource, name, directory in (
    ("configmap", "app-config", "/app/configs"),
    ("secret", "app-secret", "/app/secrets"),
):
    data = json.loads(kubectl("get", resource, name, "-o", "json"))["data"]
    for key, value in data.items():
        expected = base64.b64decode(value) if resource == "secret" else value.encode()
        actual = kubectl("exec", pod, "--", "cat", f"{directory}/{key}")
        assert actual == expected, f"Unexpected contents in {directory}/{key}"
        print(f"Verified {directory}/{key}")
PY
```

Verify that writes to both mounts fail with a read-only filesystem error:

```sh
kubectl -n todoapp exec "$POD" -- python -c '
import errno
for directory in ("/app/configs", "/app/secrets"):
    try:
        with open(directory + "/write-check", "w") as stream:
            stream.write("test")
    except OSError as error:
        assert error.errno == errno.EROFS, error
        print(directory + " is read-only")
    else:
        raise AssertionError(directory + " unexpectedly allowed a write")
'
```

## Check data survives pod replacement

```sh
kubectl -n todoapp exec "$POD" -- sh -c 'echo volume-check > /app/data/volume-check.txt'
kubectl -n todoapp rollout restart deployment/todoapp
kubectl -n todoapp rollout status deployment/todoapp --timeout=300s
POD=$(kubectl -n todoapp get pods -l app=todoapp -o jsonpath='{.items[0].metadata.name}')
kubectl -n todoapp exec "$POD" -- cat /app/data/volume-check.txt
kubectl -n todoapp exec "$POD" -- rm /app/data/volume-check.txt
```

Expect `volume-check`. The claim explicitly selects the `todoapp-data` PV, with
class `standard`, `ReadWriteMany`, capacity `1Gi`, and reclaim policy `Delete`.
The PV uses `/data/todoapp` on the node. In the supplied kind configuration,
every node mounts the host's `/tmp` at `/data`, so the backing directory is
`/tmp/todoapp` and is shared by those nodes.

On other clusters, hostPath directories are local to each node; declaring
`ReadWriteMany` does not make them shared. Use this example with a single node
or the supplied kind mounts. A hostPath volume also does not enforce the 1Gi
quota. The requested `Delete` policy is declared, but hostPath has no built-in
automatic deletion support; backing data may need manual cleanup after removing
the claim and volume.

This task mounts persistent storage at `/app/data`. The existing image keeps its
SQLite database at `/app/db.sqlite3`; only files written under `/app/data` are
covered by this volume.
