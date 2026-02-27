# توثيق API - RAG-ARC

## نظرة عامة

التطبيق يعمل على: `http://localhost:8000`  
Swagger UI: `http://localhost:8000/docs`

---

## المصادقة

كل الـ endpoints (عدا `/auth/*`) تتطلب **JWT Token**.

### تسجيل مستخدم جديد
```http
POST /auth/register
Content-Type: application/json

{
  "username": "ahmed",
  "password": "password123"
}
```

### تسجيل الدخول
```http
POST /auth/login
Content-Type: application/json

{
  "username": "ahmed",
  "password": "password123"
}
```
**الرد:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "bearer"
}
```

### استخدام التوكن
أضف في كل طلب:
```
Authorization: Bearer <access_token>
```

---

## Knowledge Base (قاعدة المعرفة)

### رفع ملف
```http
POST /knowledge/upload
Authorization: Bearer <token>
Content-Type: multipart/form-data

file: <الملف>
knowledge_base_name: "اسم-قاعدة-المعرفة"
```
**الملفات المدعومة:** PDF, DOCX, TXT, HTML, Excel, صور

### قائمة قواعد المعرفة
```http
GET /knowledge/list
Authorization: Bearer <token>
```

### حذف ملف
```http
DELETE /knowledge/file/{file_id}
Authorization: Bearer <token>
```

---

## RAG Inference (الاستدلال)

### سؤال مباشر (بدون جلسة)
```http
POST /rag/query
Authorization: Bearer <token>
Content-Type: application/json

{
  "query": "ما هو RAG-ARC؟",
  "knowledge_base_name": "اسم-قاعدة-المعرفة",
  "top_k": 5
}
```

### محادثة مع سياق (جلسة)
```http
POST /rag/chat
Authorization: Bearer <token>
Content-Type: application/json

{
  "session_id": "uuid-هنا",
  "query": "أخبرني المزيد عن هذا",
  "knowledge_base_name": "اسم-قاعدة-المعرفة"
}
```

---

## Session Management (إدارة الجلسات)

### إنشاء جلسة
```http
POST /session/create
Authorization: Bearer <token>
Content-Type: application/json

{
  "name": "محادثة جديدة"
}
```

### قائمة الجلسات
```http
GET /session/list
Authorization: Bearer <token>
```

### حذف جلسة
```http
DELETE /session/{session_id}
Authorization: Bearer <token>
```

---

## Health Check

```http
GET /
```
**الرد:** `"ok"`

---

## MCP (Model Context Protocol)

المنفذ: `http://localhost:8000/mcp`  
للاستخدام مع Claude Desktop أو أي MCP client.

---

## أمثلة بـ cURL

### تسجيل + رفع ملف + سؤال
```bash
# 1. تسجيل مستخدم
curl -X POST http://localhost:8000/auth/register \
  -H "Content-Type: application/json" \
  -d '{"username":"test","password":"test123"}'

# 2. تسجيل دخول
TOKEN=$(curl -s -X POST http://localhost:8000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"test","password":"test123"}' | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")

# 3. رفع ملف PDF
curl -X POST http://localhost:8000/knowledge/upload \
  -H "Authorization: Bearer $TOKEN" \
  -F "file=@document.pdf" \
  -F "knowledge_base_name=my-kb"

# 4. طرح سؤال
curl -X POST http://localhost:8000/rag/query \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"query":"ما محتوى الملف؟","knowledge_base_name":"my-kb"}'
```
