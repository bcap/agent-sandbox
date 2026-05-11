.PHONY: build up down

build:
	./run-with-env.sh docker compose build

up:
	./run-with-env.sh docker compose up -d

down:
	./run-with-env.sh docker compose down

vnc:
	vncviewer localhost:5900
