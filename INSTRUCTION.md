My instruction:

Run, Enter this command: "./bootstrap.sh" from the project root first

App running

command:
kubectl get pods -n todoapp


The pod should show `1/1` in the READY column and `Running` in STATUS.


command:
kubectl get pv,pvc -n todoapp

Both `pv` and `pvc` should have the status `Bound`.


ConfgiMap data is mounted as files

commands:
kubectl exec -n todoapp deploy/todoapp -- ls /app/configs
kubectl exec -n todoapp deploy/todoapp -- cat /app/configs/PYTHONUNBUFFERED


Every key from `app-config` should appear as a file in `/app/configs`, and the file content should match the value from `configMap.yml`. The mount is read-only, so this command must fail with a read-only file system error:

command:
kubectl exec -n todoapp deploy/todoapp -- touch /app/configs/test



Secret data is mounted as files

command:
kubectl exec -n todoapp deploy/todoapp -- ls /app/secrets


Every key from `app-secret` should appear as a file in `/app/secrets`. The mount is read-only, so this command must fail with a read-only file system error:

command:
kubectl exec -n todoapp deploy/todoapp -- touch /app/secrets/test