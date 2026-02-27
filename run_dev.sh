#!/bin/bash
# ============================================================
# RAG-ARC Development Startup Script (GitHub Codespace)
# يشغّل الخدمات مباشرةً بدون Docker للـ app
# ============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

log()  { echo -e "${BLUE}[INFO]${NC} $1"; }
ok()   { echo -e "${GREEN}[OK]${NC}   $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
err()  { echo -e "${RED}[ERR]${NC}  $1"; }

BACKGROUND=false
PORT=8000
[[ "$1" == "--background" || "$1" == "-b" ]] && BACKGROUND=true

echo ""
echo -e "${CYAN}╔══════════════════════════════════════╗${NC}"
echo -e "${CYAN}║      RAG-ARC Development Server      ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════╝${NC}"
echo ""

# ── 1. تحميل متغيرات البيئة ──────────────────────────────
if [ ! -f ".env" ]; then
    err ".env not found. Run: cp .env.example .env"
    exit 1
fi
source .env
ok "Environment loaded"

# ── 2. إنشاء المجلدات ─────────────────────────────────────
mkdir -p data local models data/parsed_files local/files
ok "Directories ready"

# ── 3. شبكة Docker ────────────────────────────────────────
docker network create rag-arc-network 2>/dev/null && ok "Network created" || warn "Network already exists"

# ── 4. PostgreSQL ─────────────────────────────────────────
if docker ps --format '{{.Names}}' | grep -q "^rag-arc-postgres$"; then
    warn "PostgreSQL already running"
else
    log "Starting PostgreSQL on port ${POSTGRES_PORT:-5555}..."
    docker run -d \
        --name rag-arc-postgres \
        --network rag-arc-network \
        -p "${POSTGRES_PORT:-5555}:5432" \
        -e POSTGRES_USER="${POSTGRES_USER:-postgres}" \
        -e POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-123}" \
        -e POSTGRES_DB="${POSTGRES_DB:-rag_arc}" \
        -v rag-arc-postgres-data:/var/lib/postgresql/data \
        postgres:16-alpine > /dev/null
    ok "PostgreSQL started"
fi

# ── 5. Redis ──────────────────────────────────────────────
if docker ps --format '{{.Names}}' | grep -q "^rag-arc-redis$"; then
    warn "Redis already running"
else
    log "Starting Redis on port ${REDIS_PORT:-6379}..."
    docker run -d \
        --name rag-arc-redis \
        --network rag-arc-network \
        -p "${REDIS_PORT:-6379}:6379" \
        -v rag-arc-redis-data:/data \
        redis:7-alpine redis-server --appendonly yes > /dev/null
    ok "Redis started"
fi

# ── 6. Neo4j ──────────────────────────────────────────────
if docker ps --format '{{.Names}}' | grep -q "^rag-arc-neo4j$"; then
    warn "Neo4j already running"
else
    log "Starting Neo4j on ports 7474/7687..."
    docker run -d \
        --name rag-arc-neo4j \
        --network rag-arc-network \
        -p 7474:7474 -p 7687:7687 \
        -e "NEO4J_AUTH=neo4j/${NEO4J_PASSWORD:-12345678}" \
        -e 'NEO4J_PLUGINS=["apoc"]' \
        -e 'NEO4J_dbms_security_procedures_unrestricted=apoc.*' \
        -v rag-arc-neo4j-data:/data \
        -v rag-arc-neo4j-logs:/logs \
        neo4j:latest > /dev/null
    ok "Neo4j started"
fi

# ── 7. انتظار PostgreSQL ──────────────────────────────────
log "Waiting for PostgreSQL..."
for i in $(seq 1 30); do
    docker exec rag-arc-postgres pg_isready -U "${POSTGRES_USER:-postgres}" > /dev/null 2>&1 \
        && ok "PostgreSQL ready" && break
    echo -n "."
    sleep 1
done

# ── 8. التحقق من uvicorn ──────────────────────────────────
UVICORN_CMD="python3 -m uvicorn"
if command -v uvicorn &> /dev/null; then
    UVICORN_CMD="uvicorn"
fi

echo ""
echo -e "${CYAN}══════════════════════════════════════════${NC}"
echo -e "${GREEN}  Starting FastAPI App on port ${PORT}...${NC}"
echo -e "${YELLOW}  ⏱  First load takes 3-5 minutes (model download/loading)${NC}"
echo -e "${CYAN}══════════════════════════════════════════${NC}"
echo ""
echo -e "  🌐 API:     ${GREEN}http://localhost:${PORT}/${NC}"
echo -e "  📚 Swagger: ${GREEN}http://localhost:${PORT}/docs${NC}"
echo -e "  🔷 Neo4j:   ${GREEN}http://localhost:7474${NC}"
echo ""

# ── 9. تشغيل التطبيق ──────────────────────────────────────
if [ "$BACKGROUND" = true ]; then
    nohup $UVICORN_CMD main:app \
        --host 0.0.0.0 \
        --port "$PORT" \
        --log-level info \
        > /tmp/rag-arc-app.log 2>&1 &
    echo "PID: $!"
    ok "App started in background. Logs: tail -f /tmp/rag-arc-app.log"
else
    $UVICORN_CMD main:app \
        --host 0.0.0.0 \
        --port "$PORT" \
        --log-level info \
        --reload
fi
