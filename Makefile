SHELL := /bin/bash
IP := $(shell terraform -chdir=infra output -raw public_ip 2>/dev/null)

.PHONY: up down deploy logs local

up:
	terraform -chdir=infra init
	terraform -chdir=infra apply -auto-approve -var my_ip=$$(curl -s https://checkip.amazonaws.com) -var image=$(IMAGE)

down:
	terraform -chdir=infra destroy -auto-approve -var my_ip=$$(curl -s https://checkip.amazonaws.com) -var image=$(IMAGE)

deploy:
	ssh -o StrictHostKeyChecking=no ubuntu@$(IP) 'sudo k3s kubectl apply -f /root/app.yaml'

logs:
	ssh -o StrictHostKeyChecking=no ubuntu@$(IP) 'sudo k3s kubectl logs deploy/opsboard --tail=50'

local:
	docker build -t opsboard:local app/
	docker run --rm -p 8000:8000 -e CHECKS=https://example.com opsboard:local
