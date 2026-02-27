# توثيق RAG-ARC

## الملفات

| الملف | المحتوى |
|-------|---------|
| [setup-guide.md](setup-guide.md) | دليل الإعداد والتشغيل خطوة بخطوة |
| [api-reference.md](api-reference.md) | توثيق جميع الـ API endpoints |
| [architecture.md](architecture.md) | بنية المشروع والمكوّنات |
| [disk-analysis.md](disk-analysis.md) | تحليل استهلاك المساحة |

---

## تشغيل سريع (Codespace)

```bash
# تشغيل كل الخدمات دفعة واحدة
./run_dev.sh

# أو في الخلفية
./run_dev.sh --background
```

بعد ~3-5 دقائق:
- 🌐 **API:** http://localhost:8000/
- 📚 **Swagger:** http://localhost:8000/docs
- 🔷 **Neo4j:** http://localhost:7474

---

## الخدمات الجارية

| الخدمة | المنفذ | الحالة |
|--------|--------|--------|
| FastAPI App | `8000` | ✅ |
| PostgreSQL | `5555` | ✅ |
| Redis | `6379` | ✅ |
| Neo4j | `7474` / `7687` | ✅ |

---

## متغيرات البيئة الهامة

| المتغير | القيمة الافتراضية | الوصف |
|---------|-------------------|-------|
| `OPENAI_API_KEY` | - | مفتاح API للـ LLM |
| `OPENAI_BASE_URL` | `https://api.siliconflow.cn/v1` | رابط API |
| `LLM_MODEL_NAME` | `Qwen/Qwen3-7B-Instruct` | اسم نموذج اللغة |
| `EMBEDDING_MODEL_NAME` | `Qwen/Qwen3-Embedding-0.6B` | نموذج التضمين |
| `DEVICE` | `cpu` | جهاز التشغيل |
| `JWT_SECRET_KEY` | (مولَّد) | مفتاح التوثيق |
