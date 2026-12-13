# Makefile do ARA 380 — Teoria dos leilões em Factor.

.PHONY: build test demo grafico serve clean

build:
	./bin/ara380 --version

test:
	sh tests/testes.sh

demo:
	./bin/ara380 demo

grafico:
	./bin/ara380 grafico > assets/grafico.svg

serve:
	python3 src/web.py 3800

clean:
	rm -rf build
