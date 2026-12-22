# runbook: OpsBoard down

## Symptom
The status page does not load, or /healthz does not return 200.

## Impact
The status page is unavailable; no monitoring output for the user.

## First 5 minutes
1. ssh ubuntu@<public_ip>
2. sudo k3s kubectl get pods -o wide
3. sudo k3s kubectl describe pod -l app=opsboard | tail -20
4. sudo k3s kubectl logs deploy/opsboard --tail=100
5. If a bad release is the cause: sudo k3s kubectl rollout undo deploy/opsboard, then sudo k3s kubectl rollout status deploy/opsboard

## Escalate if
Not mitigated in 20 minutes.

## Verify recovery
curl -s -o /dev/null -w "%{http_code}\n" http://<public_ip>/  returns 200 twice in a row.
