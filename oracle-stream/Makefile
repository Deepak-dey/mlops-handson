.PHONY: check up ps down logs send results predict checks \
        k8s-check k8s-up k8s-ps k8s-topics k8s-send k8s-results k8s-lb k8s-group k8s-scale k8s-down

# .env is read by docker compose itself; the k8s targets need the same values inside make
-include .env

STAMP := $(shell date +%Y%m%d-%H%M)

check:           ## validate the compose file (needs .env: cp .env.example .env)
	docker compose config --quiet

up:              ## build and start as duration-service:<date>-<time>-<n>
	@n=1; while docker image inspect duration-service:$(STAMP)-$$n >/dev/null 2>&1; do n=$$((n+1)); done; \
	tag=$(STAMP)-$$n; IMAGE_TAG=$$tag docker compose up -d --build && \
	docker tag duration-service:$$tag duration-service:latest && echo "running duration-service:$$tag"

ps:              ## containers and their health
	docker compose ps

down:
	docker compose down

logs:
	docker compose logs -f service

send:            ## put one ride on the `rides` topic
	echo '{"ride_id":"r1","PULocationID":43,"DOLocationID":151,"trip_distance":1.2}' | docker compose exec -T redpanda rpk topic produce rides

results:         ## read what the service wrote to the `predictions` topic
	docker compose exec redpanda rpk topic consume predictions -o start -n 1

predict:         ## one ride through the HTTP API
	curl -s -X POST localhost:9696/predict -H 'Content-Type: application/json' -d '{"PULocationID": 43, "DOLocationID": 151, "trip_distance": 1.2}'

checks:          ## up + ps + black + isort + pylint + pytest   (FIX=1 make checks lets black/isort rewrite)
	./tests/run_checks.sh

# ---------------------------------------------------------------- Kubernetes (Docker Desktop)
# Run `make down` first: compose and the k8s Service both want localhost:9696.

k8s-check:       ## which cluster am I talking to?
	@kubectl config current-context
	@kubectl get nodes

k8s-up: k8s-check ## build the image, apply the manifests, wait until the copies are Ready
	kubectl apply -f k8s/redpanda.yaml -f k8s/topics.yaml
	@n=1; while docker image inspect duration-service:$(STAMP)-$$n >/dev/null 2>&1; do n=$$((n+1)); done; \
	tag=$(STAMP)-$$n; \
	docker build -t duration-service:$$tag \
	  --build-arg SKLEARN_VERSION=$(SKLEARN_VERSION) --build-arg MLFLOW_VERSION=$(MLFLOW_VERSION) . && \
	sed -e "s|__IMAGE__|duration-service:$$tag|" \
	    -e "s|__RUN_ID__|$(RUN_ID)|" \
	    -e "s|__MODEL_ARTIFACT__|$(MODEL_ARTIFACT)|" \
	    -e "s|__MLFLOW_DIR__|$(MLFLOW_DIR)|g" \
	    -e "s|__MLFLOW_ARTIFACTS_DIR__|$(MLFLOW_ARTIFACTS_DIR)|g" \
	    k8s/service.yaml | kubectl apply -f - && \
	kubectl rollout status deployment/duration-service --timeout=240s && echo "running duration-service:$$tag"

k8s-ps:          ## pods (with the node they run on), services, topics job
	kubectl get pods,svc,job -o wide

k8s-topics:      ## re-create the topics (after the redpanda pod was replaced)
	kubectl delete job create-topics --ignore-not-found
	kubectl apply -f k8s/topics.yaml

k8s-send:        ## 30 rides on the `rides` topic
	kubectl exec deploy/redpanda -- sh -c 'for i in $$(seq 1 30); do echo "{\"ride_id\":\"r$$i\",\"PULocationID\":43,\"DOLocationID\":151,\"trip_distance\":1.2}" | rpk topic produce rides; done'

k8s-results:     ## first 5 predictions on the `predictions` topic
	kubectl exec deploy/redpanda -- rpk topic consume predictions -o start -n 5

k8s-lb:          ## HTTP load balancing: 30 calls, then how many /predict calls each pod saw (counts are cumulative)
	@for i in $$(seq 1 30); do curl -s -o /dev/null -X POST localhost:9696/predict -H 'Content-Type: application/json' -d '{"PULocationID": 43, "DOLocationID": 151, "trip_distance": 1.2}'; done
	@for p in $$(kubectl get pods -l app=duration-service -o name); do echo "$$p  $$(kubectl logs $$p | grep -c 'POST /predict')"; done

k8s-group:       ## stream load balancing: which pod owns which partition of `rides`
	kubectl exec deploy/redpanda -- rpk group describe duration-scorer

k8s-scale:       ## make k8s-scale N=1   (then k8s-group: the partitions move)
	kubectl scale deployment/duration-service --replicas=$(N)

k8s-down:
	kubectl delete -f k8s/ --ignore-not-found