# Incident 01: OpsBoard unreachable (deliberate drill)

**Date:** 2026-12-22 (UTC) | **Severity:** drill, no real users | **Status:** resolved

## Summary
The status page stopped responding after I scaled the Deployment to zero replicas on purpose, to practise
detection and recovery. Service was restored in about 1.5 minutes by scaling back to one replica.

## Timeline (UTC)
| Time | Event |
|---|---|
|  | `kubectl scale deploy/opsboard --replicas=0` (deliberate) |
| +15 s | `curl` returns `000` (no response); the browser shows ERR_CONNECTION_TIMED_OUT |
| after | Checked `kubectl get deploy,pods` and `get svc,endpoints` |
| 12:21:38 | `kubectl scale deploy/opsboard --replicas=1` |
| 12:23:09 | `curl` returns `200`; endpoint `10.42.0.10:8000` present again |

## Impact
The public page was unavailable for the duration of the drill. No data was lost, because the app keeps no state.

## Detection
1. From outside: `curl -m 10 http://<ip>/` returned `000`, and the browser timed out.
2. Inside the cluster: `kubectl get deploy,pods` showed `READY 0/0` and no pods.
3. `kubectl get svc,endpoints opsboard` showed the Service still existed but had **no endpoints**.

## Root cause
The Deployment's desired replica count was 0, so Kubernetes (correctly) ran no pods. The Service stayed
up but had nothing to route to. There was no ingress or proxy in front, so clients got no HTTP response at all
(`000`) rather than a `503`.

## Resolution
Scaled the Deployment back to 1 replica and waited for `kubectl rollout status` to report success
(the readiness probe on `/readyz` passed before traffic was sent).

## Prevention (what I would do in production)
- Run at least 2 replicas, on more than one node, with a PodDisruptionBudget.
- Alert on the number of Service endpoints reaching zero, and on failed external health checks.
- Restrict who can scale or edit Deployments (RBAC), and keep changes in Git (GitOps).
- Add an ingress or load balancer so failures return a clear 503 and can be monitored.
