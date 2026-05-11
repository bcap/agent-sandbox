.PHONY: build up down

build:
	./run-with-env.sh docker compose build

up:
	./run-with-env.sh docker compose up -d

down:
	./run-with-env.sh docker compose down

shell:
	./run-with-env.sh docker compose exec -it sandbox /bin/bash

vnc:
	vncviewer localhost:5900
