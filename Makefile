up:
	docker compose up -d
build:
	docker compose build --no-cache --force-rm
init:
	@make build
	@make up
rebuild:
	@make destroy
	@make init
stop:
	docker compose stop
down:
	docker compose down --remove-orphans
restart:
	@make down
	@make up
destroy:
	docker compose down --rmi all --volumes --remove-orphans
destroy-volumes:
	docker compose down --volumes --remove-orphans
ps:
	docker compose ps
logs:
	docker compose logs
logs-watch:
	docker compose logs --follow
log-tf:
	docker compose logs tf
log-tf-watch:
	docker compose logs --follow tf
tf:
	docker compose exec tf bash
# コンテナの中で 1 行のコマンドを動かす（ssh 越しや Claude から使う。手で入るときは make tf）
# 例: make run CMD='DRY=1 GPUS="0 1 2" python scripts/launch.py P'
# CMD に $ は書けない（make が展開する）
run:
	@test -n "$$CMD" || { echo 'CMD を指定する: make run CMD="..."'; exit 2; }
	docker compose exec -T -w /home/ec2-user/repo tf bash -lc "$$CMD"
# run と同じだが、起動してすぐ戻る。ssh を切っても止まらない
run-bg:
	@test -n "$$CMD" || { echo 'CMD を指定する: make run-bg CMD="..."'; exit 2; }
	docker compose exec -d -w /home/ec2-user/repo tf bash -lc "$$CMD"
DIR ?= logs/tensorboard
PORT ?= 8787
.PHONY: tb tb-stop
tb:
	@if docker compose exec -T -w /home/ec2-user/repo tf bash -lc 'pgrep -f "[t]ensorboard.*--port $(PORT)" >/dev/null'; then \
		echo "TensorBoard は port $(PORT) ですでに起動しています"; \
	else \
		docker compose exec -d -w /home/ec2-user/repo tf bash -lc 'tensorboard --logdir "$(DIR)" --port $(PORT) --bind_all' && \
		echo "TensorBoard: http://<server>:$(PORT)"; \
	fi
tb-stop:
	@docker compose exec -T -w /home/ec2-user/repo tf bash -lc 'if pkill -f "[t]ensorboard.*--port $(PORT)"; then echo "TensorBoard を port $(PORT) で停止しました"; else echo "port $(PORT) で動作中の TensorBoard はありません"; fi'
ml:
	docker compose exec tf mlflow server --host 0.0.0.0
llm-up:
	docker compose --profile llm up -d vllm
llm-down:
	docker compose --profile llm stop vllm
llm-logs:
	docker compose logs --follow vllm
server-list:
	docker compose exec tf bash -c 'jupyter server list'
cp-sshkey:
	docker cp ~/.ssh/id_rsa `docker-compose ps -q tf`:/root/.ssh/
code-server:
	docker compose exec tf /usr/local/bin/start_code_server.sh
code-server-bg:
	docker compose exec -d tf start_code_server.sh
