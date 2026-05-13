.PHONY: core-build devcontainer-build

core-build:
	docker compose build rage-core

core-run: core-build
	docker compose run --rm rage-core


devcontainer-build: core-build
	docker compose -f .devcontainer/docker-compose.yml build rage-devcontainer


redis-start:
	docker compose up -d rage-redis

redis-stop:
	docker compose stop rage-redis

redis-flush:
	docker compose exec rage-redis redis-cli FLUSHALL

redis-restart: redis-stop redis-start


falkordb-start:
	docker compose up -d rage-falkordb
	@cat baners/falkordb.txt

falkordb-stop:
	docker compose stop rage-falkordb

falkordb-restart: falkordb-stop falkordb-start
