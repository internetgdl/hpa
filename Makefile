IMAGE_NAME  := hpa-demo
IMAGE_TAG   := latest
FULL_IMAGE  := $(IMAGE_NAME):$(IMAGE_TAG)

.PHONY: help build load apply setup load-start load-stop watch top clean

# ─────────────────────────────────────────────────────────────────────────────
help:
	@echo ""
	@echo "  make setup       — full setup (metrics-server + build + load + apply)"
	@echo "  make build       — build Docker image"
	@echo "  make load        — load image into minikube"
	@echo "  make apply       — apply all k8s manifests"
	@echo "  make load-start  — deploy load generator"
	@echo "  make load-stop   — remove load generator"
	@echo "  make watch       — watch HPA scaling in real time"
	@echo "  make top         — show pod CPU/memory usage"
	@echo "  make clean       — delete everything from the cluster"
	@echo ""

# ─────────────────────────────────────────────────────────────────────────────
build:
	@echo "==> Building $(FULL_IMAGE)"
	docker build -t $(FULL_IMAGE) ./app

load: build
	@echo "==> Loading image into minikube"
	minikube image load $(FULL_IMAGE)

apply:
	@echo "==> Applying Kubernetes manifests"
	kubectl apply -f k8s/deployment.yaml
	kubectl apply -f k8s/service.yaml
	kubectl apply -f k8s/hpa.yaml
	@echo "==> Waiting for deployment to be ready..."
	kubectl rollout status deployment/hpa-demo --timeout=90s

# ─────────────────────────────────────────────────────────────────────────────
setup: load apply
	@echo ""
	@echo "==> Enabling metrics-server addon (safe to run if already enabled)"
	minikube addons enable metrics-server
	@echo ""
	@echo "✓ Setup complete!"
	@echo ""
	@echo "  Next steps:"
	@echo "    make load-start   — start sending load"
	@echo "    make watch        — watch HPA scale up (in another terminal)"
	@echo "    make top          — live pod resource usage"

# ─────────────────────────────────────────────────────────────────────────────
load-start:
	@echo "==> Starting load generator"
	kubectl apply -f k8s/load-generator.yaml

load-stop:
	@echo "==> Stopping load generator"
	kubectl delete -f k8s/load-generator.yaml --ignore-not-found

# ─────────────────────────────────────────────────────────────────────────────
watch:
	@echo "==> Watching HPA (Ctrl+C to stop)"
	watch -n 5 "kubectl get hpa hpa-demo && echo '' && kubectl get pods -l app=hpa-demo"

top:
	@echo "==> Live resource usage (Ctrl+C to stop)"
	watch -n 5 "kubectl top pods -l app=hpa-demo --sort-by=cpu 2>/dev/null || echo 'metrics not ready yet, retrying...'"

# ─────────────────────────────────────────────────────────────────────────────
clean:
	kubectl delete -f k8s/ --ignore-not-found
	@echo "✓ All resources removed"
