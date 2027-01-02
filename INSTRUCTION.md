# Deploy and validate the ToDo volumes

Run the examples from the repository root in Bash (Git Bash works on Windows). The script and examples use the current kubectl context. Confirm that it points to the intended cluster before deploying. For the hostPath persistence check, use a single-node cluster. In Git Bash, disable MSYS path conversion so paths passed to kubectl stay Linux paths.

```bash
export MSYS_NO_PATHCONV=1
kubectl config current-context
ns=todoapp
pv=todoapp-task8-data
kubectl get nodes,storageclasses,pv
kubectl get pvc,deploy,svc -A
```

## Deploy

The manifests use namespace `todoapp` and NodePort `30007`. Run `bash bootstrap.sh` from the repository root on a cluster where those names, the PV and its host directory are available for this lab. If another lab owns them, use the isolated deployment below instead. The script applies the Namespace, PV, PVC, ConfigMap, Secret, both Services, Deployment and HPA, then waits for rollout. HPA metrics require a working resource metrics API.

For an isolated run, use a fresh namespace, PV name and node directory. The temporary manifest copies also let Kubernetes allocate an unused NodePort. Keep the shell variables for the checks below. Run this block once in a fresh shell after the setup above.

```bash
set -euo pipefail
ns=todoapp-pv8-validation
pv=todoapp-task8-validation-data
test -z "$(kubectl get ns "$ns" --ignore-not-found -o name)"
test -z "$(kubectl get pv "$pv" --ignore-not-found -o name)"
lab=$(mktemp -d ./.pv8-XXXXXX)
mkdir "$lab/.infrastructure"
cp bootstrap.sh "$lab/"
for f in pv.yml pvc.yml .infrastructure/*.yml; do
  sed -e "s/namespace: todoapp$/namespace: $ns/" \
      -e "s/todoapp-task8-data/$pv/g" \
      -e 's|/todoapp-task8/data|/todoapp-task8-validation/data|' \
      -e '/^    nodePort: 30007$/d' < <(tr -d '\r' < "$f") > "$lab/$f"
done
sed -i "s/name: todoapp$/name: $ns/" "$lab/.infrastructure/namespace.yml"
kubectl apply -f "$lab/.infrastructure/namespace.yml"
kubectl apply --dry-run=server --validate=strict -f "$lab/pv.yml" -f "$lab/pvc.yml" -f "$lab/.infrastructure" -o name
( cd "$lab" && bash ./bootstrap.sh )
```

## Check binding and HTTP

```bash
app=(kubectl -n "$ns")
kubectl get pv "$pv" -o wide
"${app[@]}" get pvc todoapp-data -o wide
"${app[@]}" get deploy,pods,svc,hpa
pod=$("${app[@]}" get pod -l app=todoapp -o jsonpath='{.items[0].metadata.name}')
"${app[@]}" exec "$pod" -- python -c 'from urllib.request import urlopen; print([(p, urlopen("http://todoapp-service"+p).status) for p in ("/", "/api/health", "/api/ready")])'
```

Both volume objects should show `Bound`, class `standard`, `1Gi` and `RWX`. Check the PV claim column and PVC volume column against each other. The static pair matches by name and class without dynamic provisioning. HTTP requests through the ClusterIP Service should return 200.

## Check projected files and mount permissions

The ConfigMap contains only one key, so its expected sorted file list is `["PYTHONUNBUFFERED"]`. With one key, the order is trivial. Kubernetes does not guarantee directory listing order.

```bash
"${app[@]}" exec "$pod" -- sh -c 'for f in /app/configs/*; do printf "%s=" "${f##*/}"; cat "$f"; echo; done'
"${app[@]}" exec "$pod" -- ls -1 /app/secrets
```

Expect `PYTHONUNBUFFERED=1` and a Secret file named `SECRET_KEY`. Compare every mounted file with the repository manifest, including its exact bytes. The following commands stream the source data to Python and print only the verified names. Run with shell tracing disabled.

```bash
set -eo pipefail
for source in .infrastructure/confgiMap.yml .infrastructure/secret.yml; do
  kubectl create --dry-run=client -f "$source" -o json |
    "${app[@]}" exec -i "$pod" -- python -c '
import base64, json, sys
from pathlib import Path
obj = json.load(sys.stdin)
secret = obj["kind"] == "Secret"
folder = Path("/app/secrets" if secret else "/app/configs")
expected = obj["data"]
names = sorted(p.name for p in folder.iterdir() if not p.name.startswith(".."))
assert names == sorted(expected), names
if not secret:
    assert names == ["PYTHONUNBUFFERED"], names
    assert (folder / "PYTHONUNBUFFERED").read_bytes() == b"1"
for key, value in sorted(expected.items()):
    assert (folder / key).read_bytes() == (base64.b64decode(value) if secret else value.encode()), key
    print("Verified", folder / key)'
done
"${app[@]}" exec "$pod" -- python -c '
import os, tempfile, errno
for path in ("/app/data", "/app/configs", "/app/secrets"):
    readonly = bool(os.statvfs(path).f_flag & os.ST_RDONLY)
    assert readonly == (path != "/app/data"), path
    try:
        with tempfile.TemporaryFile(dir=path): pass
    except OSError as err:
        assert readonly and err.errno == errno.EROFS, path
    else:
        assert not readonly, path
    print(path, "read-only" if readonly else "writable", "uid", os.geteuid())'
```

## Check persistence after Pod replacement

Run this only on the Deployment for this exercise. Create a unique marker, replace the Pods through a rolling restart and read it from a new Pod. The check removes only its own marker.

```bash
marker=$("${app[@]}" exec "$pod" -- mktemp /app/data/pv-check.XXXXXXXX)
marker=${marker%$'\r'}
"${app[@]}" exec "$pod" -- sh -c 'printf "%s" "$1" > "$2"' sh "$pod" "$marker"
"${app[@]}" rollout restart deployment/todoapp
"${app[@]}" rollout status deployment/todoapp --timeout=180s
"${app[@]}" wait --for=delete "pod/$pod" --timeout=120s
newpod=$("${app[@]}" get pods -l app=todoapp -o jsonpath='{.items[0].metadata.name}')
test "$newpod" != "$pod"
"${app[@]}" exec "$newpod" -- sh -c 'test "$(cat "$1")" = "$2" && rm "$1"' sh "$marker" "$pod"
"${app[@]}" exec "$newpod" -- python manage.py test
```

The image runs as UID 0 and can write to the root-owned directory created by `DirectoryOrCreate`. SQLite uses `/app/db.sqlite3` in each container. Only files written under `/app/data` use the PVC. Kubernetes declares RWX for this exercise, but the host directory is local to one node. Leave the PVC in place. The `Delete` policy alone does not guarantee removal of physical hostPath data.
