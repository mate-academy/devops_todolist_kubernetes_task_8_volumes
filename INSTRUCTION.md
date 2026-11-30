First, run this command from the project root:

command:
./bootstrap.sh


App is running

command:
kubectl get pods -n todoapp

The pod should show `1/1` in the READY column and `Running` in STATUS.

command:
kubectl get pv,pvc -n todoapp


Both `pv` and `pvc` should have the status `Bound`.

ConfigMap data is mounted as files

The ConfigMap `app-config` has one key, in this order:

1. `PYTHONUNBUFFERED` (value `1`)

command (compare the expected keys with the mounted files):

diff <(printf 'PYTHONUNBUFFERED\n') \
     <(kubectl exec -n todoapp deploy/todoapp -- ls /app/configs)


Empty output means the mounted files match the expected keys and their order.

command (check the file content):
kubectl exec -n todoapp deploy/todoapp -- cat /app/configs/PYTHONUNBUFFERED


The output should be `1`, the same value as in `configMap.yml`.

The mount is read-only, so this command must fail with a read-only file system error:
kubectl exec -n todoapp deploy/todoapp -- touch /app/configs/test


Secret data is mounted as files

command:
kubectl exec -n todoapp deploy/todoapp -- ls /app/secrets


Every key from `app-secret` should appear as a file in `/app/secrets`.

The mount is read-only, so this command must fail with a read-only file system error:

kubectl exec -n todoapp deploy/todoapp -- touch /app/secrets/test