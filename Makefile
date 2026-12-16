-include .env

SONAR_HOST_URL ?= http://sonarqube:9000
SONAR_NETWORK ?= sonar-net

# GitHub setzt GITHUB_REPOSITORY und GITHUB_SHA, Image-Namen müssen klein sein
REPOSITORY ?= $(shell echo "$${GITHUB_REPOSITORY:-local/m324-grade-compass}" | tr '[:upper:]' '[:lower:]')
IMAGE ?= ghcr.io/$(REPOSITORY)/backend
TAG ?= $(or $(GITHUB_SHA),local)
DB_URL ?= jdbc:postgresql://localhost:5432/gcdb
DB_USER ?= gcdbUser

export MSYS_NO_PATHCONV=1

ifeq ($(OS),Windows_NT)
DOCKER_USER :=
else
DOCKER_USER := --user "$$(id -u):$$(id -g)"
endif

.PHONY:test

test:
	cd backend && mvn test

.PHONY:clean

clean:
	cd backend && mvn clean

.PHONY:coverage

coverage:
	cd backend && mvn test dependency:copy-dependencies

.PHONY:linting

linting: coverage
ifndef SONAR_TOKEN
	$(error SONAR_TOKEN fehlt: .env.example nach .env kopieren und Token eintragen)
endif
	docker run --rm $(DOCKER_USER) --network $(SONAR_NETWORK) \
		-e SONAR_HOST_URL=$(SONAR_HOST_URL) \
		-e SONAR_TOKEN=$(SONAR_TOKEN) \
		-v "$(CURDIR):/usr/src" \
		sonarsource/sonar-scanner-cli

.PHONY:docker

docker:
	docker build -t grade-compass-backend:latest backend

.PHONY:docker-clean

docker-clean:
	-docker rm -f grade-compass-backend gc-backend-1 gc-backend-2
	cd backend && docker compose down
	-docker rmi grade-compass-backend:latest grade-compass-backend:1.0 grade-compass-backend:2.0

.PHONY:native-deps

native-deps:
	sudo apt-get update && sudo apt-get install -y zlib1g-dev

.PHONY:native

native:
	cd backend && mvn -B -Pnative native:compile -DskipTests

.PHONY:image

image: native
	docker build --build-arg DB_URL=$(DB_URL) --build-arg DB_USER=$(DB_USER) \
		--label org.opencontainers.image.source=https://github.com/$(REPOSITORY) \
		-t $(IMAGE):$(TAG) -t $(IMAGE):latest backend

.PHONY:registry-login

registry-login:
	@echo "$$REGISTRY_TOKEN" | docker login ghcr.io -u "$$REGISTRY_USER" --password-stdin

.PHONY:push

push: registry-login
	docker push $(IMAGE):$(TAG)
	docker push $(IMAGE):latest
