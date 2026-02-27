# دليل الإعداد والتشغيل - RAG-ARC

## المتطلبات الأساسية

| المكوّن | الإصدار | الدور |
|---------|---------|-------|
| Python | ≥ 3.11 | لغة البرمجة الأساسية |
| Docker | أي إصدار حديث | تشغيل قواعد البيانات |
| uv / pip | أحدث | مدير الحزم |
| RAM | ≥ 8 GB | تشغيل النماذج على CPU |

---

## الخدمات المطلوبة

| الخدمة | الدور | المنفذ الخارجي |
|--------|-------|----------------|
| PostgreSQL 16 | تخزين المستخدمين والمعرفة والجلسات | `5555` |
| Redis 7 | الكاش وتخزين المحادثات | `6379` |
| Neo4j | قاعدة بيانات الـ Graph (HippoRAG) | `7687` (bolt) / `7474` (UI) |
| FastAPI App | الـ API الرئيسي | `8000` |

---

## الإعداد الأول (مرة واحدة)

### 1. استنساخ المشروع
```bash
git clone https://github.com/AIahmedshrf/MYRAG-ARC.git
cd MYRAG-ARC
```

### 2. تثبيت الحزم
```bash
# باستخدام uv (موصى به)
uv sync

# أو باستخدام pip
pip install -e .
```

### 3. إعداد ملف البيئة
```bash
cp .env.example .env
```

ثم عدّل `.env`:
```env
# مفتاح API (SiliconFlow مجاني)
OPENAI_API_KEY=sk-...
OPENAI_BASE_URL=https://api.siliconflow.cn/v1
LLM_MODEL_NAME=Qwen/Qwen3-7B-Instruct

# نموذج التضمين (يُحمَّل محلياً)
EMBEDDING_MODEL_NAME=Qwen/Qwen3-Embedding-0.6B
DEVICE=cpu

# JWT (ولّد بـ: openssl rand -hex 32)
JWT_SECRET_KEY=<مفتاح-عشوائي>
```

### 4. توليد JWT Secret
```bash
openssl rand -hex 32
```

---

## التشغيل في وضع التطوير (Codespace)

### الطريقة السريعة
```bash
./run_dev.sh
```

### أو خطوة بخطوة:

```bash
# 1. إنشاء شبكة Docker
docker network create rag-arc-network 2>/dev/null || true

# 2. إنشاء مجلدات البيانات
mkdir -p data local models data/parsed_files local/files

# 3. تشغيل PostgreSQL
source .env
docker run -d \
  --name rag-arc-postgres \
  --network rag-arc-network \
  -p ${POSTGRES_PORT:-5555}:5432 \
  -e POSTGRES_USER=${POSTGRES_USER:-postgres} \
  -e POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-123} \
  -e POSTGRES_DB=${POSTGRES_DB:-rag_arc} \
  -v rag-arc-postgres-data:/var/lib/postgresql/data \
  postgres:16-alpine

# 4. تشغيل Redis
docker run -d \
  --name rag-arc-redis \
  --network rag-arc-network \
  -p 6379:6379 \
  -v rag-arc-redis-data:/data \
  redis:7-alpine redis-server --appendonly yes

# 5. تشغيل Neo4j
docker run -d \
  --name rag-arc-neo4j \
  --network rag-arc-network \
  -p 7474:7474 -p 7687:7687 \
  -e NEO4J_AUTH=neo4j/${NEO4J_PASSWORD:-12345678} \
  -e NEO4J_PLUGINS='["apoc"]' \
  -v rag-arc-neo4j-data:/data \
  neo4j:latest

# 6. انتظار PostgreSQL
until docker exec rag-arc-postgres pg_isready -U postgres; do sleep 1; done

# 7. تشغيل التطبيق (التحميل قد يأخذ 3-5 دقائق)
python3 -m uvicorn main:app --host 0.0.0.0 --port 8000 --log-level info
```

---

## التشغيل بـ Docker (الإنتاج)

```bash
# بناء الصورة
./build.sh

# التشغيل
./start.sh

# الإيقاف
./stop.sh
```

---

## التحقق من التشغيل

```bash
# فحص الصحة
curl http://localhost:8000/

# يجب أن يرجع: "ok"
```

| الرابط | الوصف |
|--------|-------|
| http://localhost:8000/ | Health Check |
| http://localhost:8000/docs | Swagger UI (API التفاعلية) |
| http://localhost:8000/redoc | ReDoc Documentation |
| http://localhost:7474 | Neo4j Browser |

---

## مدة التشغيل

| المرحلة | الوقت |
|---------|-------|
| بدء الخدمات (Docker) | ~30 ثانية |
| تحميل نموذج التضمين | ~1-2 دقيقة |
| تحميل نموذج Re-ranker | ~1-2 دقيقة |
| التطبيق جاهز | **~3-5 دقائق** |

---

## إيقاف التشغيل

```bash
# إيقاف التطبيق
pkill -f "uvicorn main:app"

# إيقاف الخدمات
docker stop rag-arc-postgres rag-arc-redis rag-arc-neo4j
docker rm rag-arc-postgres rag-arc-redis rag-arc-neo4j
```
