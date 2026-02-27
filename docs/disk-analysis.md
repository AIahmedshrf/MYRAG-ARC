# تحليل استهلاك المساحة - RAG-ARC

## الصورة الكاملة

```
Filesystem: overlay (63G total, 28G used)
Mounted on: /workspaces
```

## توزيع المساحة

| المسار | الحجم | السبب |
|--------|-------|-------|
| `/home/codespace/.cache/uv` | **5.8 GB** | كاش مدير الحزم `uv` |
| `/home/codespace/.local/lib/python3.12` | **5.8 GB** | مكتبات Python المثبتة |
| `/usr/local` | **3.5 GB** | أدوات النظام والـ toolchain |
| `/usr/lib` | **1.3 GB** | مكتبات النظام |
| `/usr/share` | **1.1 GB** | ملفات مشاركة النظام |
| `/usr/bin` | **534 MB** | الأدوات الثنائية |
| `/workspaces/MYRAG-ARC` | **200 MB** | كود المشروع نفسه |

## السبب الرئيسي

المشروع يعتمد على مكتبات AI/ML ثقيلة جداً:

```
torch==2.4.1+cu121    → ~3 GB (مكتبة التعلم العميق)
transformers==4.51.3  → ~1 GB (نماذج Hugging Face)
faiss-cpu             → ~200 MB (فهرسة المتجهات)
sentence-transformers → ~300 MB
+ نماذج Qwen المحلية في ./models/
```

## Docker (بعد التشغيل)

بعد تشغيل `./run_dev.sh`:
```
Images: postgres:16-alpine + redis:7-alpine + neo4j:latest → ~2 GB إضافية
```

## توصيات

1. **لا تحذف** `/home/codespace/.local/lib/python3.12` - هذه الحزم المثبتة
2. **يمكن حذف** الكاش بأمان: `uv cache clean` (يعيد التحميل عند الحاجة)
3. **النماذج المحلية** (`/workspaces/MYRAG-ARC/models/`) ستنمو مع التجارب

## إيضاح: لماذا 28 GB؟

| السبب | الحجم التقريبي |
|-------|----------------|
| Python + مكتبات AI | ~12 GB |
| أدوات Codespace + VS Code | ~10 GB |
| Docker images (بعد الـ build) | ~2 GB |
| المشروع نفسه | ~200 MB |
| **المجموع** | **~24-28 GB** |

هذا **طبيعي تماماً** لمنصة RAG تعمل على CPU.
