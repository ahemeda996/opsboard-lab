#!/bin/bash
set -euxo pipefail
apt-get update -y
apt-get install -y curl

# 1 GB swap so k3s and the app fit comfortably on a 1 GB instance
if [ ! -f /swapfile ]; then
  fallocate -l 1G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--write-kubeconfig-mode 644 --disable traefik" sh -
mkdir -p /root/.kube
cp /etc/rancher/k3s/k3s.yaml /root/.kube/config
cat > /root/app.yaml <<'MANIFEST'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: opsboard
spec:
  replicas: 1
  selector:
    matchLabels: { app: opsboard }
  template:
    metadata:
      labels: { app: opsboard }
    spec:
      containers:
        - name: opsboard
          image: ${image}
          env:
            - name: ENV
              value: "prod"
            - name: CHECKS
              value: "${checks}"
          ports: [{ containerPort: 8000 }]
          readinessProbe:
            httpGet: { path: /readyz, port: 8000 }
            initialDelaySeconds: 3
          livenessProbe:
            httpGet: { path: /healthz, port: 8000 }
            initialDelaySeconds: 10
          resources:
            requests: { cpu: 50m, memory: 64Mi }
            limits:   { cpu: 300m, memory: 192Mi }
---
apiVersion: v1
kind: Service
metadata:
  name: opsboard
spec:
  type: LoadBalancer
  selector: { app: opsboard }
  ports: [{ port: 80, targetPort: 8000 }]
MANIFEST
sleep 20
kubectl apply -f /root/app.yaml
