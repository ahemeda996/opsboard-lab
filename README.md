# OpsBoard

A small status page that checks a few services and shows whether they are up.

Live demo: running on AWS during the build and destroyed afterwards to avoid cost (screenshot below).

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
make up IMAGE=ghcr.io/<user>/opsboard-lab:<tag>
curl -s -o /dev/null -w "%{http_code}\n" http://$(terraform -chdir=infra output -raw public_ip)/
make down
```

## Cost
A single t3.micro with a 16 GB gp3 disk, with no NAT gateway. Free-tier or credit coverage depends on the AWS account.
Destroyed at the end of every session with `make down`.

## What broke and how I fixed it
These happened while building this project; the first build used the same code, and I rebuilt it cleanly afterwards.
1. `git push` was rejected because my GitHub CLI token lacked the `workflow` scope, so GitHub refused to accept
   `.github/workflows/*.yml`. Fixed with `gh auth refresh -s workflow`.
2. The Trivy step scanned `:<full-sha>` while the build pushed `:<7-char-sha>`, so it could not find the image.
   Fixed by saving the image name in `$GITHUB_ENV` and using `${{ env.IMAGE }}`.
3. The deploy workflow ran in parallel with CI, so it could try to roll out an image that was not built yet.
   Fixed by triggering it with `workflow_run` only after `ci` succeeds on `main`.
4. The Terraform starter failed validation (several arguments on one line, a subnet reference that does not exist).
   I rewrote the blocks, let AWS pick the default subnet, and opened SSH (key-only) so GitHub-hosted runners can deploy.
5. The first automatic deploy failed with "can't connect without a private SSH key" because the `EC2_SSH_KEY` secret was missing.
   Fixed by setting the secret and re-running only the failed job.
6. The page loaded in one browser but hung in another: the browser upgraded `http://` to `https://`, and the server serves plain HTTP only.
   Next step is a domain with TLS.

## Next steps
- Argo CD instead of a direct kubectl apply
- Prometheus and Grafana for latency history
- Nightly backup of the check history to S3
