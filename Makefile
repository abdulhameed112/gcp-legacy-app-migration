.PHONY: legacy-up legacy-down tf-fmt tf-init tf-validate tf-plan tf-destroy smoke-test

PROJECT_ID ?= your-gcp-project-id
REGION     ?= us-east1

legacy-up:
	docker compose -f legacy-app/docker-compose.yml up -d --build

legacy-down:
	docker compose -f legacy-app/docker-compose.yml down -v

tf-fmt:
	terraform -chdir=terraform fmt -recursive

tf-init:
	terraform -chdir=terraform init

tf-validate:
	terraform -chdir=terraform validate

tf-plan:
	terraform -chdir=terraform plan -var="project_id=$(PROJECT_ID)" -var="region=$(REGION)"

tf-destroy:
	terraform -chdir=terraform destroy -var="project_id=$(PROJECT_ID)" -var="region=$(REGION)"

smoke-test:
	python3 scripts/smoke_test.py --target http://localhost:8080 --expected-rows 5
