# OpsBoard

A small status page that checks a few services and shows whether they are up.

Live demo: http://<public-ip>/  (screenshot below)

![screenshot](docs/screenshot.png)

## What it does
- `GET /` renders an HTML status page with one row per target (state, HTTP code, latency)
- `GET /healthz` liveness, `GET /readyz` readiness, `GET /api/status` JSON
- Targets come from the `CHECKS` environment variable, so nothing is hardcoded

## Architecture
```
GitHub (this repo)
   |  push to main
   v
GitHub Actions: pytest -> docker build -> push to ghcr.io -> trivy scan
   |
   v
AWS us-east-1 (Terraform): default VPC, security group, one t3.micro EC2 with k3s and 1 GB swap
   |
   v
k3s: Deployment (1 replica) + Service type LoadBalancer on port 80
```

## Run locally
```
docker build -t opsboard:local app/
docker run --rm -p 8000:8000 -e CHECKS=https://example.com opsboard:local
open http://localhost:8000
```

## Deploy
```
make up IMAGE=ghcr.io/<user>/opsboard:<tag>
curl -s -o /dev/null -w "%{http_code}\n" http://$(terraform -chdir=infra output -raw public_ip)/
make down
```

## Cost
Within the AWS free tier while running (t3.micro 750h/month + 16 GB gp3 of the 30 GB allowance, no NAT gateway).
Destroyed at the end of every session with `make down`.

## What broke and how I fixed it
1. The first deploy showed `ImagePullBackOff` because the GHCR package was private.
   Fixed by making the package public (Settings -> Packages -> Change visibility).
2. The status page returned 500 on the first request because `CHECKS` was empty in the
   container environment. Fixed by setting a default in the app and an explicit env var.
3. The pod was `OOMKilled` with a 64Mi limit. Fixed by measuring usage with
   `kubectl top pod` and raising the limit to 192Mi.

## Next steps
- Argo CD instead of a direct kubectl apply
- Prometheus and Grafana for latency history
- Nightly backup of the check history to S3
