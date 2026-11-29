.PHONY: check up ps down logs send results predict checks \
        k8s-check k8s-up k8s-ps k8s-topics k8s-send k8s-results k8s-lb k8s-group k8s-scale k8s-down

# .env is read by docker compose itself; the k8s targets need the same values inside make

-include .env

STAMP := $(shell date +%Y%m%d-%H%M)

check:				## validate the compose file (needs .env: cp .env.example .env)
	docker compose config --quite

up: 					## build and start as duration-service:<date>-<time>-<n>
	@n=1; while docker image inspect duration-service:$(STAMP)-$$n >/dev/null 2>&1; do n=$$((n+1)); done; \
	tag=$(STAMP)-$$n; IMAGE_TAG=$$tag docker compose up -d --build && \
	docker tag duration-service:$$tag duration-service:latest && echo "running duration-service:$$tag"

ps:
	docker compose ps

down:
	docker compose down

logs:
	docker compose log -f service

send:
	echo '{"ride_id":"r1","PULocationID":43,"DOLocationID":151,"trip_distance":1.2}' | docker compose exec -T redpanda rpk topic produce rides

results:
	docker compose exec redpanda rpk topic consume predictions -o start -n 1

predict:
	curl -s -X POST localhost:9696/predict -H 'Content-Type: application/json' -d '{"PULocationID": 43, "DOLocationID": 151, "trip_distance": 1.2}'

checks:
	.tests/run_checks.sh

# ---------------------------------------------------------------- Kubernetes (Docker Desktop)
# Run `make down` first: compose and the k8s Service both want localhost:9696.
