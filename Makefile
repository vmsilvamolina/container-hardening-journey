REGISTRY ?= localhost:5001
TAG      ?= dev
IMAGE    := $(REGISTRY)/hardening-journey:$(TAG)
SBOM_DIR := sbom

export REGISTRY TAG

.PHONY: help test lint build registry push-local attestations sbom scan sign verify clean

help: ## Show targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-14s %s\n", $$1, $$2}'

test: ## Run unit tests
	npm test

lint: ## Lint the Dockerfile with hadolint (container, no install needed)
	docker run --rm -i hadolint/hadolint:2.16.1@sha256:e34c5043282e5d76212d5aff8e0cf002fb9348d6ccf19bd487b4a4675a16ff6d < Dockerfile

build: ## Build the image locally (no attestations, loaded into the engine)
	docker buildx bake --set app.attest= --load

registry: ## Start a throwaway local registry on port 5001
	@docker start hj-registry >/dev/null 2>&1 || docker run -d --name hj-registry -p 5001:5000 registry:2 >/dev/null
	@echo "registry running at localhost:5001"

push-local: ## Build with SBOM + provenance and push to the local registry
	docker buildx bake --push

attestations: ## Show the SBOM and provenance attached to the pushed image
	docker buildx imagetools inspect $(IMAGE) --format '{{ json .SBOM.SPDX.packages }}' | head -c 600; echo
	docker buildx imagetools inspect $(IMAGE) --format '{{ json .Provenance.SLSA.buildDefinition.externalParameters }}'

sbom: ## Export SBOMs to ./sbom (BuildKit SPDX + Trivy CycloneDX)
	@mkdir -p $(SBOM_DIR)
	docker buildx imagetools inspect $(IMAGE) --format '{{ json .SBOM.SPDX }}' > $(SBOM_DIR)/buildkit.spdx.json
	trivy image --quiet --format cyclonedx --output $(SBOM_DIR)/trivy.cdx.json $(IMAGE)
	@ls -lh $(SBOM_DIR)

scan: ## Vulnerability scan of the pushed image
	trivy image --quiet --severity HIGH,CRITICAL $(IMAGE)

sign: ## Sign the pushed image by digest (local key, no Rekor)
	scripts/sign.sh $(IMAGE)

verify: ## Verify the signature with cosign.pub
	scripts/verify.sh $(IMAGE)

clean: ## Remove generated SBOMs
	rm -rf $(SBOM_DIR)
