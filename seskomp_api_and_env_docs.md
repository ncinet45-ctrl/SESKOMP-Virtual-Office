# Dokumentasi Kontrak API & Konfigurasi — SESKOMP VIRTUAL OFFICE

Dokumen ini melengkapi skema pangkalan data PostgreSQL (`seskomp_schema.sql`) dengan kontrak *REST API* bahagian pelayan (*backend*), mekanisme keselamatan kawalan Admin, serta templat konfigurasi persekitaran (`.env.example`).

---

## 1. Prinsip Keselamatan & Integriti Backend

1. **Pengasingan API Key:** Semua kunci integrasi luaran (`LLM_API_KEY`, `VISION_AI_API_KEY`, `OCR_API_KEY`, `STT_API_KEY`, `TTS_API_KEY`) disimpan dan dipanggil hanya di laluan `/api/*` di pelayan. Jika nilai konfigurasi masih `PERLU_DIISI`, endpoint mesti memulangkan `503 Service Unavailable` dengan status `unconfigured` tanpa berpura-pura berjaya.
2. **Kawalan Akses Berasaskan Peranan (RBAC):**
   - `admin`: Akses penuh ke semua empat bilik (`opr`, `meeting`, `finance`, `special_task`), pendaftaran pengguna baharu, pengesahan kewangan, kelulusan tugasan AI, serta eksport/pemulihan sandaran.
   - `user`: Terhad kepada senarai `allowed_rooms` yang ditetapkan oleh Admin dan tidak boleh meluluskan transaksi kewangan atau pemadaman muktamad tanpa pengesahan.
3. **Jejak Audit & Penanda Data:** Setiap mutasi data direkodkan ke jadual `audit_logs` (`before_json` dan `after_json`). Medan rasmi yang belum diisi ditandakan sebagai `PERLU DIISI`.

---

## 2. Definisi Endpoint REST API

### A. Autentikasi & Pengurusan Pengguna
| Kaedah | Laluan Endpoint | Peranan | Keterangan Fungsi |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/auth/login` | Awam | Mengesahkan `email` & `password`, mencipta sesi dalam `user_sessions`, dan merekodkan `LOGIN` dalam `audit_logs`. |
| `POST` | `/api/auth/logout` | Sah | Membatalkan sesi semasa (`revoked_at`) dan merekodkan `LOGOUT`. |
| `POST` | `/api/auth/change-password` | Sah | Mengesahkan kata laluan semasa sebelum mengemas kini `password_hash`. |
| `POST` | `/api/users` | `admin` | Mendaftarkan pengguna baharu dengan penetapan `role` dan `allowed_rooms`. |
| `PATCH` | `/api/users/:id` | `admin` | Mengaktifkan/menyahaktifkan akaun atau mengemas kini kebenaran bilik pengguna. |

### B. Pengurusan Folder, Dokumen & Versi
| Kaedah | Laluan Endpoint | Peranan | Keterangan Fungsi |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/folders?room=opr` | Sah | Mendapatkan senarai folder khusus mengikut bilik (`opr`, `meeting`, `finance`, `special_task`). |
| `GET` | `/api/documents` | Sah | Carian dan penapisan dokumen mengikut `room_code`, `folder_id`, `school_unit`, `status`, dan kata kunci `q`. |
| `POST` | `/api/documents` | Sah | Memuat naik dokumen baharu ke storan objek selamat, menyimpan metadata, dan mencipta versi `1` dalam `document_versions`. |
| `PATCH` | `/api/documents/:id` | Sah | Menukar nama, memindahkan folder, menyalin, atau mengemas kini status dokumen serta menyimpan versi baharu. |
| `POST` | `/api/documents/:id/restore` | `admin` | Memulihkan dokumen kepada nombor versi terdahulu daripada `document_versions`. |
| `DELETE` | `/api/documents/:id` | `admin` | Memadam dokumen selepas pengesahan eksplisit Admin dan merekodkan `before_json` dalam `audit_logs`. |

### C. Empat Bilik Operasi Maya
| Kaedah | Laluan Endpoint | Bilik / Staf | Keterangan Fungsi |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/rooms/opr` | Bilik OPR (Suria) | Menyimpan atau mengemas kini rekod OPR bersama `template_id` (1–15) dan susunan gambar program. |
| `POST` | `/api/rooms/opr/analyze-photos` | Bilik OPR (Suria) | Menghantar imej ke Vision AI untuk cadangan kapsyen draf (memulangkan status `unconfigured` jika `VISION_AI_API_KEY` belum diisi). |
| `POST` | `/api/rooms/meeting` | Bilik Mesyuarat (Jane) | Menyimpan maklumat mesyuarat (16 komponen rasmi), transkripsi, dan senarai `meeting_action_items`. |
| `POST` | `/api/rooms/meeting/transcribe` | Bilik Mesyuarat (Jane) | Menukar fail rakaman audio kepada draf transkripsi melalui STT API pelayan. |
| `GET` | `/api/rooms/finance/summary` | Bilik Akaun (Sofie) | Mengira jumlah pendapatan, perbelanjaan, baki semasa, invois, dan bil belum dibayar daripada `financial_transactions`. |
| `POST` | `/api/rooms/finance/transactions` | Bilik Akaun (Sofie) | Merekod transaksi baharu (`income`, `expense`, `invoice`, `bill`, `tax_draft`) dengan status awal `pending_admin`. |
| `POST` | `/api/rooms/finance/transactions/:id/confirm` | `admin` | Pengesahan rasmi Admin bagi pembayaran, invois, atau semakan dalaman draf cukai LHDN. |
| `POST` | `/api/rooms/special-task` | Bilik Tugas Khas (Maya) | Menyimpan draf kertas kerja, analisis, pelan pelaksanaan, dan jadual tindakan (`milestones_json`). |

### D. AI Command Centre, Offline Sync & Sandaran
| Kaedah | Laluan Endpoint | Peranan | Keterangan Fungsi |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/command-centre/dispatch` | Sah | Menghalakan arahan teks/suara kepada staf AI berkaitan (`suria`, `jane`, `sofie`, `maya`) atau tugasan rentas bilik. |
| `POST` | `/api/command-centre/:id/decide` | `admin` | Meluluskan (`approved`) atau menolak (`rejected`) hasil kerja AI sebelum dimuktamadkan. |
| `POST` | `/api/sync/batch` | Sah | Memproses *queue* operasi dari `IndexedDB` secara idempoten berdasarkan `client_op_id` dan mengesan konflik versi. |
| `GET` | `/api/system/integrations` | `admin` | Memaparkan status konfigurasi sebenar setiap perkhidmatan AI/storan tanpa mendedahkan nilai kunci API. |
| `POST` | `/api/system/backup` | `admin` | Menjana pakej sandaran pangkalan data dan metadata dokumen untuk dimuat turun atau dipulihkan. |

---

## 3. Fail Konfigurasi Contoh (`.env.example`)

```dotenv
# ============================================================================
# SESKOMP VIRTUAL OFFICE — FAIL KONFIGURASI CONTOH (.env.example)
# Salin fail ini kepada .env.local dan isi nilai sebenar di pelayan sahaja.
# JANGAN dedahkan sebarang API Key atau Secret dalam kod frontend.
# ============================================================================

# --- 1. APLIKASI & KESELAMATAN ---
NODE_ENV=production
APP_NAME="SESKOMP VIRTUAL OFFICE"
APP_URL=http://localhost:3000
APP_DEFAULT_LOCALE=ms-MY
SESSION_SECRET=PERLU_DIISI_JANA_KUNCI_RAWAK_64_AKSARA
ENCRYPTION_KEY=PERLU_DIISI_KUNCI_PENYULITAN_32_BYTES

# --- 2. PANGKALAN DATA (POSTGRESQL / SUPABASE) ---
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/seskomp_virtual_office?sslmode=require
SUPABASE_URL=PERLU_DIISI
SUPABASE_SERVICE_ROLE_KEY=PERLU_DIISI

# --- 3. STORAN OBJEK & DOKUMEN ---
STORAGE_PROVIDER=s3
STORAGE_BUCKET=seskomp-virtual-office-docs
STORAGE_REGION=ap-southeast-1
STORAGE_ENDPOINT=PERLU_DIISI
STORAGE_ACCESS_KEY_ID=PERLU_DIISI
STORAGE_SECRET_ACCESS_KEY=PERLU_DIISI

# --- 4. INTEGRASI AI (BACKEND ORCHESTRATOR SAHAJA) ---
# Jika dibiarkan PERLU_DIISI, sistem akan memaparkan status "Belum Disambung"
# dan beroperasi dalam mod draf/rekod tempatan tanpa berpura-pura berjaya.
LLM_PROVIDER=PERLU_DIISI
LLM_API_KEY=PERLU_DIISI
LLM_MODEL=PERLU_DIISI

VISION_AI_PROVIDER=PERLU_DIISI
VISION_AI_API_KEY=PERLU_DIISI

OCR_PROVIDER=PERLU_DIISI
OCR_API_KEY=PERLU_DIISI

STT_PROVIDER=PERLU_DIISI
STT_API_KEY=PERLU_DIISI

TTS_PROVIDER=PERLU_DIISI
TTS_API_KEY=PERLU_DIISI

# --- 5. SANDARAN & NOTIFIKASI E-MEL (PILIHAN) ---
SMTP_HOST=PERLU_DIISI
SMTP_PORT=587
SMTP_USER=PERLU_DIISI
SMTP_PASS=PERLU_DIISI
BACKUP_RETENTION_DAYS=90
```
