
# Makefile - 편의 명령어들

.PHONY: help setup start stop restart logs clean check-health demo-load

# 기본 도움말
help:
	@echo "Redis Usage Analyzer - 사용 가능한 명령어들:"
	@echo "  setup        - 초기 설정 (디렉토리 생성, 권한 설정)"
	@echo "  start        - 모든 서비스 시작"
	@echo "  stop         - 모든 서비스 중지"
	@echo "  restart      - 모든 서비스 재시작"
	@echo "  logs         - 실시간 로그 확인"
	@echo "  check-health - 서비스 상태 확인"
	@echo "  demo-load    - 데모용 Redis 부하 생성"
	@echo "  clean        - 모든 데이터 삭제 (주의!)"
	@echo ""
	@echo "브라우저에서 확인:"
	@echo "  Grafana:    http://localhost:3000 (admin/admin123)"
	@echo "  Prometheus: http://localhost:9090"
	@echo "  Metrics:    http://localhost:9121/metrics"

# 초기 설정
setup:
	@echo "🔧 초기 설정 중..."
	@mkdir -p deploy/prometheus/rules
	@mkdir -p deploy/redis
	@mkdir -p grafana/provisioning/datasources
	@mkdir -p grafana/provisioning/dashboards
	@mkdir -p grafana/dashboards
	@mkdir -p deploy/alertmanager
	@cp .env.example .env 2>/dev/null || echo ".env 파일이 이미 존재합니다"
	@echo "✅ 초기 설정 완료"

# 서비스 시작
start: setup
	@echo "🚀 서비스 시작 중..."
	@docker-compose up -d
	@echo "✅ 서비스 시작 완료"
	@echo ""
	@make check-urls

# 서비스 중지
stop:
	@echo "🛑 서비스 중지 중..."
	@docker-compose down
	@echo "✅ 서비스 중지 완료"

# 서비스 재시작
restart: stop start

# 실시간 로그 확인
logs:
	@docker-compose logs -f

# 특정 서비스 로그
logs-redis:
	@docker-compose logs -f redis

logs-exporter:
	@docker-compose logs -f redis-exporter

logs-prometheus:
	@docker-compose logs -f prometheus

logs-grafana:
	@docker-compose logs -f grafana

# 서비스 상태 확인
check-health:
	@echo "🔍 서비스 상태 확인 중..."
	@echo "Redis:"
	@docker-compose exec redis redis-cli ping || echo "  ❌ Redis 연결 실패"
	@echo "Redis Exporter:"
	@curl -s http://localhost:9121/metrics > /dev/null && echo "  ✅ Redis Exporter 정상" || echo "  ❌ Redis Exporter 연결 실패"
	@echo "Prometheus:"
	@curl -s http://localhost:9090/-/healthy > /dev/null && echo "  ✅ Prometheus 정상" || echo "  ❌ Prometheus 연결 실패"
	@echo "Grafana:"
	@curl -s http://localhost:3000/api/health > /dev/null && echo "  ✅ Grafana 정상" || echo "  ❌ Grafana 연결 실패"

# 접속 URL 출력
check-urls:
	@echo ""
	@echo "🌐 서비스 접속 URL:"
	@echo "  Grafana:    http://localhost:3000 (admin/admin123)"
	@echo "  Prometheus: http://localhost:9090"
	@echo "  Redis 메트릭: http://localhost:9121/metrics"
	@echo ""

# 데모용 부하 생성
demo-load:
	@echo "🔥 Redis 부하 생성 중..."
	@docker-compose exec redis-client redis-cli -h redis -p 6379 eval "\
		for i=1,1000 do \
			redis.call('set', 'demo:key:' .. i, 'value' .. i); \
			redis.call('get', 'demo:key:' .. math.random(1,100)); \
			redis.call('incr', 'demo:counter'); \
		end; \
		return 'Load test completed'" 0

# 테스트 환경 시작 (부하 테스트 컨테이너 포함)
start-test:
	@docker-compose --profile testing up -d
	@make check-urls

# 모든 데이터 삭제 (주의!)
clean:
	@echo "⚠️  모든 데이터가 삭제됩니다. 10초 후 진행..."
	@sleep 10
	@docker-compose down -v
	@docker volume prune -f
	@echo "🗑️  데이터 삭제 완료"

# 메트릭 확인
check-metrics:
	@echo "📊 Redis 메트릭 확인:"
	@curl -s http://localhost:9121/metrics | grep -E "(redis_up|redis_commands_total|redis_memory_used_bytes)" | head -10

# Redis CLI 접속
redis-cli:
	@docker-compose exec redis redis-cli

# 개발 모드 (코드 변경시 자동 재시작)
dev:
	@docker-compose up --build
