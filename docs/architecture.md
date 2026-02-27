# بنية المشروع - RAG-ARC Architecture

## نظرة عامة

RAG-ARC هو نظام **Retrieval-Augmented Generation** متكامل يجمع بين ثلاث طرق استرجاع:

```
                ┌─────────────────────────────────────────────┐
                │            RAG-ARC API Server               │
                │         (FastAPI + Uvicorn :8000)            │
                └──────────┬──────────────────────────────────┘
                           │
          ┌────────────────┼────────────────┐
          ▼                ▼                ▼
     ┌─────────┐    ┌──────────┐     ┌─────────────┐
     │  Dense  │    │  BM25    │     │  HippoRAG   │
     │Retriever│    │Retriever │     │  (Neo4j)    │
     │(FAISS)  │    │(Tantivy) │     │  Graph RAG  │
     └────┬────┘    └────┬─────┘     └──────┬──────┘
          │              │                  │
          └──────────────┴──────────────────┘
                         │
                    RRF Fusion
                    (Reranker)
                         │
                    LLM Answer
               (SiliconFlow/OpenAI)
```

---

## مكوّنات النظام

### 1. طبقة الاسترجاع (Retrieval)

| المكوّن | الملف | الدور |
|---------|-------|-------|
| Dense Retriever | `core/retrieval/dense.py` | بحث دلالي بالمتجهات (FAISS) |
| BM25 Retriever | `core/retrieval/tantivy_bm25.py` | بحث نصي كلاسيكي |
| HippoRAG Neo4j | `core/retrieval/pruned_hipporag_neo4j.py` | بحث بالـ Graph Knowledge |
| Multipath | `core/retrieval/multipath.py` | دمج النتائج بـ RRF |

### 2. طبقة المعرفة (Knowledge)

| المكوّن | الملف | الدور |
|---------|-------|-------|
| Parser Combinator | `core/file_management/parser_combinator.py` | تحليل الملفات |
| Chunker | `core/file_management/chunker/` | تقطيع النصوص |
| Index Manager | `core/file_management/index_manager.py` | إدارة الفهارس |

### 3. أنواع الـ Parsers

| Parser | الدور |
|--------|-------|
| Native | تحليل سريع للنصوص |
| DOTS OCR | OCR للصور والـ PDF الممسوح |
| VLM OCR | تحليل بصري بنماذج اللغة (Qwen-VL) |

### 4. قواعد البيانات

| قاعدة البيانات | الدور |
|----------------|-------|
| PostgreSQL | المستخدمون، الملفات، الـ chunks، الجلسات |
| Redis | كاش الرسائل والجلسات |
| Neo4j | Knowledge Graph (HippoRAG) |
| FAISS | فهرس المتجهات (ملفات محلية) |
| Tantivy | فهرس BM25 (ملفات محلية) |

---

## هيكل المجلدات

```
MYRAG-ARC/
├── main.py                 # نقطة الدخول
├── app_registration.py     # تسجيل المكوّنات
├── .env                    # متغيرات البيئة
├── pyproject.toml          # إعدادات المشروع
│
├── api/                    # طبقة الـ API
│   ├── routers/           # مسارات HTTP
│   └── mcp/               # Model Context Protocol
│
├── application/            # منطق التطبيق
│   ├── account/           # إدارة المستخدمين
│   ├── knowledge/         # إدارة المعرفة
│   └── rag_inference/     # الاستدلال
│
├── core/                   # المنطق الأساسي
│   ├── retrieval/         # طرق الاسترجاع
│   ├── file_management/   # معالجة الملفات
│   ├── rerank/            # إعادة الترتيب
│   └── query_rewrite/     # إعادة صياغة الاستعلام
│
├── config/                 # الإعدادات
│   └── json_configs/      # إعدادات JSON
│
├── encapsulation/         # تغليف المكتبات الخارجية
│   ├── database/          # تجريد قواعد البيانات
│   └── llm/               # تجريد النماذج
│
├── framework/             # الإطار الأساسي
│   ├── register.py        # نظام التسجيل
│   └── config.py          # إدارة الإعدادات
│
├── data/                   # بيانات الفهارس (مولّدة)
├── models/                 # النماذج المحلية (مُحمَّلة)
├── local/                  # ملفات المستخدمين
└── docs/                   # التوثيق
```

---

## نماذج الذكاء الاصطناعي

| النموذج | الدور | الحجم |
|---------|-------|-------|
| `Qwen/Qwen3-Embedding-0.6B` | تضمين النصوص | ~1.2 GB |
| `Qwen/Qwen3-Reranker-0.6B` | إعادة ترتيب النتائج | ~1.2 GB |
| `Qwen/Qwen3-7B-Instruct` (API) | توليد الإجابات | (API فقط) |

---

## تدفق معالجة الملف (Upload → Index)

```
ملف PDF/DOCX/TXT
      │
      ▼
   Parser (Native/OCR/VLM)
      │
      ▼
   Chunker (تقطيع إلى chunks)
      │
      ├──► FAISS Indexer (تضمين + حفظ)
      ├──► BM25 Indexer (تحليل نصي)
      └──► Neo4j Indexer (استخراج كيانات + Graph)
```

## تدفق الاستعلام (Query → Answer)

```
سؤال المستخدم
      │
      ▼
   Query Rewrite (إعادة صياغة)
      │
      ▼
   ┌─────────────────────────────┐
   │ Dense + BM25 + HippoRAG     │
   │ (بحث متوازٍ)                │
   └─────────────────────────────┘
      │
      ▼
   RRF Fusion (دمج النتائج)
      │
      ▼
   Reranker (إعادة ترتيب)
      │
      ▼
   LLM (توليد الإجابة)
      │
      ▼
   الإجابة النهائية
```
