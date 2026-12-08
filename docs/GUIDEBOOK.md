# Hermes Coder Guidebook (Omarchy Linux)

Panduan operasional lengkap untuk menjalankan workflow **Hermes Coder** (adaptasi arsitektur video Wanderloots `BDdy1MamCfE`) yang terisolasi murni sebagai asisten coding dengan **`coder` sebagai sticky default Hermes**, terhubung langsung ke **Second Brain MCP (Obsidian LLM Wiki)**, memakai **`agy`** sebagai coding CLI utama (dengan fallback ringan `codex`/`opencode`/`copilot`), serta verifikasi **local-only zero-billing** di workstation Arch-based Omarchy Linux (`15 GiB` RAM, RTX 2050 `4 GB` VRAM).
Seluruh perintah dalam dokumen ini diverifikasi terhadap **Hermes Agent `v0.23.6`** dan dikelola sebagai Single Source of Truth dari repository `~/Projects/github/npcmaul/hermes-coder`.

---

## Daftar Isi

1. [Peta 3 Workflow & Batas Tegas Hermes vs OpenBot](#1-peta-3-workflow--batas-tegas-hermes-vs-openbot)
2. [Arsitektur Sistem, Second Brain MCP & Peta File](#2-arsitektur-sistem-second-brain-mcp--peta-file)
3. [Bootstrap 1-Kali di Host (Pra-Syarat Wajib)](#3-bootstrap-1-kali-di-host-pra-syarat-wajib)
4. [Sinkronisasi Reproducible via `scripts/install.sh`](#4-sinkronisasi-reproducible-via-scriptsinstallsh)
5. [Profil `coder` Default, `SOUL.md`, dan Batas `AGENTS.md`](#5-profil-coder-default-soulmd-dan-batas-agentsmd)
6. [Integrasi Second Brain MCP (Obsidian LLM Wiki)](#6-integrasi-second-brain-mcp-obsidian-llm-wiki)
7. [Hardened Docker Backend & Manajemen RAM 15 GiB](#7-hardened-docker-backend--manajemen-ram-15-gib)
8. [Routing Coding CLI (`agy` Utama + Fallback Ringan)](#8-routing-coding-cli-agy-utama--fallback-ringan)
9. [Playbook End-to-End 1 Fitur (7 Fase Persis Video)](#9-playbook-end-to-end-1-fitur-7-fase-persis-video)
10. [Local-Only Testing Layer & Zero-Billing GitHub PR Gate](#10-local-only-testing-layer--zero-billing-github-pr-gate)
11. [Self-Evolving Skills (`/learn` & Curator)](#11-self-evolving-skills-learn--curator)
12. [Keamanan, Emergency Stop, Backup & Hygiene](#12-keamanan-emergency-stop-backup--hygiene)
13. [Troubleshooting Playbook](#13-troubleshooting-playbook)
14. [Cheat Sheet Perintah Harian (`v0.23.6`)](#14-cheat-sheet-perintah-harian-v0236)

---

## 1. Peta 3 Workflow & Batas Tegas Hermes vs OpenBot

Device ini memiliki pemisahan tanggung jawab yang tegas antar workflow agar tidak terjadi campur aduk konteks.

| Workflow | Repository SSoT | Runtime Target | Peran Tegas |
|---|---|---|---|
| **1. `dotfiles`** | `~/Projects/github/npcmaul/dotfiles` | Archive (tidak dipakai) | Arsip historis saja; tidak aktif di runtime mana pun. |
| **2. `pstack + openbot`** | `~/Projects/github/npcmaul/agent-stack` | `~/.gemini/`, `~/.agents/`, `~/Work/openbot-sandbox/` | Menangani workflow `backnotprop/pstack` (`@poteto` -> `@interrogator`) sekaligus asisten umum. |
| **3. `Hermes Coder`** | `~/Projects/github/npcmaul/hermes-coder` | `~/.hermes/profiles/coder/` (`◆coder` sticky default) | **Terisolasi 100% khusus asisten coding** (tanpa campur tangan asisten umum), terhubung ke `second-brain` MCP, Kanban, Desktop, dan hardened Docker sandbox. |

### Aturan Isolasi & RAM `15 GiB`

- Hermes dikunci ke `◆coder` (`hermes profile use coder`) sehingga setiap perintah `hermes ...` langsung masuk ke lingkungan coding tanpa tercampur asisten umum.
- Semua memori pengetahuan lintas proyek tetap satu sumber kebenaran di **Second Brain (`second-brain-engine`)** yang dapat diakses baik oleh `agy`/OpenBot maupun Hermes `coder` lewat protokol MCP yang sama.
- Jangan jalankan **OpenBot** bersamaan dengan **Hermes Desktop + Docker container** pada batas RAM `15 GiB` (wajib sequential turn-taking).

---

## 2. Arsitektur Sistem, Second Brain MCP & Peta File

Prinsip utama video `BDdy1MamCfE`: pisahkan **koordinator coding persisten + memori Obsidian LLM Wiki** dari **coding CLI yang bisa diganti kapan saja** (`agy` + fallback ringan) dan **lapisan verifikasi lokal**.

```mermaid
flowchart TD
    H["Human (Terminal / Hermes Desktop)"] --> P["/plan (Read-Only Exploration)"]
    SB["Second Brain MCP (Obsidian LLM Wiki, 9 Tools, SQLite FTS5)"] <--> C["Hermes Sticky Default: coder (SOUL.md + Memory)"]
    P --> K["Hermes Kanban (~/.hermes/kanban.db)"]
    K --> G["Dispatcher (hermes gateway run / kanban dispatch)"]
    G --> C
    C --> D["Hardened Docker Sandbox (3.5 GB RAM, 2 CPU, 1g /dev/shm)"]
    D --> A["Primary Coding CLI: agy"]
    D --> F["Lightweight Fallbacks: codex / opencode / copilot"]
    A --> V["4-Layer Local Verification (hermes verify + Unit + API + Playwright E2E)"]
    F --> V
    V -->|FAIL <= 3x| C
    V -->|FAIL > 3x| E["Circuit Breaker: Stop & Escalate Raw Logs"]
    V -->|PASS| PR["Git Branch + gh pr create + Zero-Billing GitHub Actions Gate"]
    PR --> M["Human Final Review & Merge"]
```

### Peta File SSoT (`hermes-coder`) -> Runtime (`~/.hermes/`)

| File di Repository `hermes-coder` | Target Sinkronisasi Runtime | Mekanisme |
|---|---|---|
| `profile/SOUL.md` | `~/.hermes/profiles/coder/SOUL.md` | Symlink via `scripts/install.sh` |
| `profile/config.template.yaml` | `~/.hermes/profiles/coder/config.yaml` | Merge YAML (melestarikan blok `model:` user) |
| `skills/agy-coder-delegation/` | `~/.hermes/profiles/coder/skills/autonomous-ai-agents/agy-coder-delegation` | Copy (`cp -a`) via `scripts/install.sh` (wajib non-symlink agar tidak di-skip oleh Docker safe-skills mount) |
| `skills/local-e2e-verification/` | `~/.hermes/profiles/coder/skills/software-development/local-e2e-verification` | Copy (`cp -a`) via `scripts/install.sh` (wajib non-symlink agar terlihat di `/root/.hermes/skills:ro`) |
| `skills/second-brain-wiki/` | `~/.hermes/profiles/coder/skills/note-taking/second-brain-wiki` | Copy (`cp -a`) via `scripts/install.sh` (wajib non-symlink agar terlihat di `/root/.hermes/skills:ro`) |
| `docs/GUIDEBOOK.md` | `~/.hermes/GUIDEBOOK.md` | Symlink via `scripts/install.sh` |
| `templates/pr-verification.yml` | Disalin ke `<target-repo>/.github/workflows/pr-verification.yml` | Manual/per-proyek |

> File runtime sensitif di `~/.hermes/` (`.env`, `auth.json`, `state.db*`, `kanban.db*`, `sessions/`) **tidak pernah** masuk ke repository Git.

---

## 3. Bootstrap 1-Kali di Host (Pra-Syarat Wajib)

Dua hal di host membutuhkan `sudo` atau login interaktif sehingga tidak bisa dieksekusi otomatis dari sandbox agent.
Jalankan sekali di terminal host sebelum sesi Docker coding pertama:

### Langkah A: Aktifkan Sudoless Docker (Cara Resmi Omarchy) & Pre-Pull Sandbox Image

Omarchy Linux menyediakan perintah resmi bawaan untuk mengaktifkan sudoless Docker (`Setup > Security > Sudoless Docker`):

```bash
omarchy-setup-security-sudoless-docker
```

> Catatan Omarchy: menambahkan user ke grup `docker` setara akses root pada Docker daemon, dan **reboot 1x** diperlukan agar sesi desktop/GUI yang sudah berjalan mewarisi grup `docker` secara konsisten (untuk manajemen kontainer visual di terminal, Omarchy juga menyediakan `omarchy-launch-docker-tui`).
> Jika ingin menonaktifkan kembali nanti, jalankan `omarchy-remove-security-sudoless-docker`.

Setelah Docker aktif tanpa `sudo`, **wajib pre-pull image sandbox Hermes sekali** agar cgroup probe (`60s` timeout) dan `docker run` (`120s` timeout) tidak gagal saat sesi pertama:

```bash
docker info --format '{{.ServerVersion}}'
docker pull nousresearch/hermes-sandbox:desktop
```

### Langkah B: Hubungkan Provider/Model untuk Profil `coder`

Atur model koordinator langsung tanpa wizard penuh (agar config Docker + `second-brain` MCP tidak tertimpa):

```bash
hermes -p coder model
```

Rekomendasi zero-billing yang sudah diverifikasi di Hermes `v0.23.6`:
- **Utama (`openai-codex`, ChatGPT/Codex Free OAuth):** pilih **`gpt-6-luna`** *(versi base `272K`, **bukan** `-900k`; bobot 20x lebih hemat kuota daripada `gpt-6-sol`)*.
- **Fallback (wajib agar tidak macet saat Codex Free kena HTTP `429`):** tambahkan **`Google AI Studio` (`gemini`, free API key dari `aistudio.google.com/apikey`)** atau **`qwen-oauth`** lewat:
  ```bash
  hermes -p coder fallback
  ```
- **Catatan status provider lain (`VERIFIED`):**
  - `agy` tidak tersedia sebagai model provider inti Hermes (hanya sebagai coding CLI delegasi lewat `agy-coder-delegation`).
  - `solstice` (Google OAuth bawaan Hermes) saat ini `BLOCKED` (`Error 403: access_denied` - app masih mode Testing Google).
  - Jangan gunakan plugin komunitas tidak resmi seperti `hermes-antigravity-auth` karena berisiko melanggar kebijakan layanan / suspend akun.
  - RTX 2050 (`4 GB` VRAM) tidak cukup kuat untuk koordinator lokal berbasis model 3B-4B.

### Langkah C: Verifikasi GitHub CLI & Benchmark Penuh

```bash
gh auth status
cd ~/Projects/github/npcmaul/hermes-coder
./scripts/smoke-test-benchmark.sh
./scripts/verify-hygiene.sh
```

---

## 4. Sinkronisasi Reproducible via `scripts/install.sh`

Kapan saja kamu mengubah `SOUL.md`, skill, atau `config.template.yaml` di repository `hermes-coder`, jalankan:

```bash
cd ~/Projects/github/npcmaul/hermes-coder
./scripts/install.sh
```

Yang dilakukan `scripts/install.sh` secara idempoten:
- Memastikan profil `coder` ada dan deskripsi Kanban-nya mutakhir.
- Mengunci `coder` sebagai sticky default Hermes (`hermes profile use coder`).
- Menyinkronkan symlink `SOUL.md`, 3 skill lokal (`agy-coder-delegation`, `local-e2e-verification`, `second-brain-wiki`), dan `GUIDEBOOK.md`.
- Mem-merge konfigurasi hardened Docker dan `mcp_servers.second-brain` ke `config.yaml` **tanpa menimpa blok `model:`** yang sudah kamu pilih di `coder setup`.
- Menginisialisasi `~/.hermes/kanban.db` dan memvalidasi config dengan `hermes -p coder config check`.

---

## 5. Profil `coder` Default, `SOUL.md`, dan Batas `AGENTS.md`

- `◆coder` adalah sticky default profile di Hermes (`hermes profile list`).
  Artinya `hermes chat`, `hermes config check`, dan `coder chat` langsung bekerja pada profil `coder`.
- **`profile/SOUL.md`** duduk di slot #1 system prompt dan hanya mengatur batas isolasi coding-only, gaya komunikasi blunt, siklus 6 langkah (`Recall -> Plan -> Track -> Delegate -> Verify -> Persist & Ship`), anti-cheating, dan circuit breaker `MAX_RETRIES=3`.
- **`<repo>/AGENTS.md`** menampung tech stack, path spesifik proyek, dan perintah build/test repo target.
  Jangan menaruh aturan repo spesifik ke dalam `SOUL.md`.

---

## 6. Integrasi Second Brain MCP (Obsidian LLM Wiki)

Persis dengan konsep Obsidian + LLM Wiki companion di video `BDdy1MamCfE`, profil `coder` sudah terhubung langsung via stdio ke `second-brain-engine` (bi-temporal SQLite FTS5, `< 1 ms` median retrieval, `~82 MB` RSS, `$0` billing).

### Status Koneksi Terverifikasi (`VERIFIED`)

```bash
hermes -p coder mcp list
hermes -p coder mcp test second-brain
```

`second-brain` mengekspos 9 tool Guarded FastMCP ke Hermes `coder`:
- **Read / Recall:** `list_context_packs`, `get_context_pack`, `search_notes`, `read_section`, `read_note`.
- **Persist / Mutate (dengan optimistic locking `expected_hash`):** `write_memory`, `update_memory`, `write_note`, `update_note`.

### Alur Kerja Second Brain Bersama `coder`

1. **Sebelum `/plan`:** skill `second-brain-wiki` mengarahkan `coder` untuk memanggil `list_context_packs` / `get_context_pack` dan `search_notes` agar keputusan arsitektur sebelumnya terbaca tanpa membuang token membaca seluruh folder.
2. **Retrieval bersih:** catatan berstatus `superseded` dan `archived` otomatis disaring keluar secara default oleh `second-brain-engine`.
3. **Sesudah fitur terverifikasi `PASS`:** keputusan desain permanen dan pelajaran akar masalah ditulis balik lewat `write_memory` / `update_memory`.
4. **Guardrail fail-closed:** `00-inbox/**` tetap read-denied dan `99-system/**` tetap write-denied.

---

## 7. Hardened Docker Backend & Manajemen RAM 15 GiB

Konfigurasi aktif di `profile/config.template.yaml` (disinkronkan ke `~/.hermes/profiles/coder/config.yaml`):

```yaml
terminal:
  backend: docker
  container_cpu: 2
  container_memory: 3584
  container_disk: 20480
  container_persistent: true
  docker_mount_cwd_to_workspace: false
  docker_network: true
  docker_shm_size: 1g
  docker_forward_env: []
  docker_extra_args:
    - --pids-limit=256
  docker_run_as_host_user: false
  persistent_shell: true
```

### Matriks Budget RAM (`15 GiB` Total)

| Mode Operasi | Estimasi RAM Terpakai | Status |
|---|---|---|
| `coder chat` (CLI/TUI) + Docker sandbox (`<= 3.5 GB`) + `second-brain` MCP (`~82 MB`) | `~4.6 - 6.1 GB` | **AMAN (Paling Ringan)** |
| `hermes dashboard --skip-build` (`127.0.0.1:9119`) + Docker sandbox | `~5.1 - 6.6 GB` | **AMAN (Hemat RAM)** |
| `hermes desktop --skip-build` (Electron) + Docker sandbox | `~6.1 - 8.6 GB` | **AMAN (Persis Video)** |
| `Hermes Desktop` + Docker sandbox + `OpenBot` bersamaan | `> 13 - 15 GB` | **TERLARANG (Risiko Swap/OOM)** |

### Kebersihan Docker Berkala

```bash
docker ps -a
docker stats --no-stream
docker system df
docker container prune -f
```

---

## 8. Routing Coding CLI (`agy` Utama + Fallback Ringan)

Skill `skills/agy-coder-delegation/SKILL.md` menentukan pemilihan mesin coding:

| Engine | Peran | Contoh Perintah Non-Interaktif |
|---|---|---|
| **`agy`** | **Utama** (arsitektur, fitur multi-file, debugging kompleks, refactor kritis) | `agy -p "<scope + criteria + verify cmd>" --mode accept-edits --effort high --output-format text` |
| **`agy --mode plan`** | Eksplorasi read-only & rancangan rencana sebelum edit | `agy -p "<scope>" --mode plan --output-format text` |
| **`codex`** | **Fallback ringan** (edit mekanis terbatas, scaffolding cepat, perbaikan lint/test) | `codex exec "<bounded task>"` |
| **`opencode`** | **Fallback ringan** (task kecil non-frontier, stub test, skrip tunggal) | `opencode run "<bounded task>"` |
| **`copilot`** | **Fallback ringan** (boilerplate terukur satu file tanpa model frontier) | `copilot -p "<bounded task>"` |

### Pola Pure-Sandbox vs Pola Hybrid

- **Pure-Sandbox (`terminal.backend: docker`, default):** semua eksekusi terisolasi di container persistent (`/workspace`); pasang coding CLI sekali di dalam container agar persisten antar sesi.
- **Hybrid (repo tepercaya di host):** ganti sementara `hermes -p coder config set terminal.backend local` + gunakan `hermes --worktree` jika ingin langsung memanggil binary host `agy`/`codex`/`opencode`/`copilot` tanpa login ulang di container, lalu kembalikan ke `docker` setelah selesai.
- Apa pun polanya, `coder` tidak pernah mempercayai exit code delegasi mentah-mentah: wajib cek `git status -s`, `git diff --stat`, dan jalankan verifikasi lokal secara independen.

---

## 9. Playbook End-to-End 1 Fitur (7 Fase Persis Video)

1. **Buka Surface & Workspace:**
   ```bash
   hermes desktop --skip-build     # atau: hermes dashboard --skip-build
   gh repo clone <owner>/<repo>
   cd <repo> && hermes verify --detect-only --save
   ```
2. **Recall & `/plan`:**
   Mulai di sesi `coder` dengan recall `second-brain` lalu `/plan <fitur + acceptance criteria>`.
   Mode `/plan` bersifat read-only sampai kamu menyetujui blueprint.
3. **Buat Board & Kartu Kanban:**
   ```bash
   hermes kanban boards create <slug-proyek> --name "<Nama Proyek>"
   hermes kanban boards use <slug-proyek>
   hermes kanban create "Implementasi <fitur>" --assignee coder --skill agy-coder-delegation --max-retries 3 --body "<scope & acceptance criteria>"
   ```
4. **Dispatch Terkontrol (RAM Safe):**
   ```bash
   hermes kanban dispatch --dry-run --max 1 --failure-limit 3
   hermes kanban dispatch --max 1 --failure-limit 3
   # atau foreground dispatcher: hermes gateway run
   hermes kanban watch
   ```
5. **Verifikasi Manual + 4-Layer Otomatis:**
   Jalankan `hermes verify`, unit/API test, dan headless Playwright E2E, lalu tutup kartu dengan bukti:
   ```bash
   hermes kanban complete <task-id> --result "Build PASS, unit/API PASS, Playwright E2E PASS."
   ```
6. **Persist ke Second Brain + Buat PR:**
   Simpan keputusan penting lewat `second-brain` (`write_memory`), lalu push branch bersih (tanpa `Co-Authored-By`):
   ```bash
   git diff --check
   git checkout -b feat/<nama-fitur>
   git commit -m "feat(<scope>): <ringkasan perubahan aktual>"
   git push -u origin feat/<nama-fitur>
   gh pr create --title "feat(<scope>): <judul>" --body "<ringkasan + hasil verifikasi>"
   ```
7. **PR Gate Hijau, Merge & Cleanup:**
   Pastikan `.github/workflows/pr-verification.yml` hijau, merge manual, lalu jalankan `hermes worktree`.

---

## 10. Local-Only Testing Layer & Zero-Billing GitHub PR Gate

Pengganti TestSprite 4.0 tanpa batas kredit `150/bulan`, dikelola oleh `skills/local-e2e-verification/SKILL.md`:

1. **Layer 1 - Static & Hygiene:** linter, typecheck, `git diff --check`, secret & anti-cheat scan.
2. **Layer 2 - Unit & Integration:** `npx vitest run` / `npm test` / `pytest -q`.
3. **Layer 3 - Live API Contract:** server lokal di port ephemeral + `trap` teardown + assertion status/JSON/auth.
4. **Layer 4 - Headless Browser E2E:** `npx playwright test --reporter=list --trace=retain-on-failure` di Chromium dengan `docker_shm_size: 1g`.
5. **GitHub PR Auto-Test Gate:** salin `templates/pr-verification.yml` ke `<target-repo>/.github/workflows/pr-verification.yml` (berjalan di menit gratis GitHub Actions).

---

## 11. Self-Evolving Skills (`/learn` & Curator)

- Gunakan `/learn <url-atau-deskripsi>` di sesi `coder` (atau tab *Skills -> Learn a skill* di Hermes Desktop) untuk menyerap skill baru.
- Percayai skill lokal sebuah repo bila diperlukan: `hermes -p coder skills trust /path/ke/repo`.
- Audit & pantau curator:
  ```bash
  hermes -p coder skills list
  hermes -p coder skills audit
  hermes -p coder curator run --dry-run
  ```

---

## 12. Keamanan, Emergency Stop, Backup & Hygiene

- **Emergency Stop:** `hermes pause` (menghentikan cron, Kanban dispatch, dan gateway turn baru seketika) dan `hermes resume`.
- **Supply-Chain Audit:** `hermes security` (scan OSV.dev untuk venv, plugin, dan MCP).
- **Backup & Export:** `hermes profile export coder` dan `hermes backup`.
- **Pre-Push Hygiene Gate:** jalankan `./scripts/verify-hygiene.sh` di `~/Projects/github/npcmaul/hermes-coder` sebelum commit/push.
- **Anti-Cheating & Circuit Breaker:** nol hapus tes, nol `skip`/`xfail`, nol dilusi assertion; berhenti setelah `MAX_RETRIES=3` kegagalan berturut-turut dan eskalasi log mentah.

---

## 13. Troubleshooting Playbook

| Gejala | Akar Masalah | Solusi Deterministik |
|---|---|---|
| `Cgroup limit probe failed` / `docker run ... timed out after 120 seconds` | Image `nousresearch/hermes-sandbox:desktop` belum di-pull lokal sehingga timeout saat download | Jalankan `docker pull nousresearch/hermes-sandbox:desktop` sekali sebelum memakai `coder`. |
| Skill custom tidak muncul di dalam container Docker (`skipping symlink in skills dir`) | Bundler `hermes-skills-safe` menolak symlink skill | Jalankan ulang `./scripts/install.sh` (versi terbaru menyalin 3 skill dengan `cp -a`, bukan symlink). |
| `HTTP 429: The usage limit has been reached` pada `openai-codex` | Kuota sementara Codex Free tercapai | Tunggu waktu reset atau pasang fallback gratis (`Google AI Studio` / `qwen-oauth`) via `hermes -p coder fallback`. |
| `permission denied ... /var/run/docker.sock` | User belum masuk grup `docker` atau sesi belum reboot | Jalankan `omarchy-setup-security-sudoless-docker`, lalu reboot 1x agar sesi desktop mewarisi grup `docker`. |
| `Providers: none connected` | Profil `coder` belum login provider LLM | Jalankan `coder setup` atau `hermes -p coder model`. |
| `hermes desktop` lambat dibuka | Tanpa `--skip-build`, Electron di-build ulang setiap launch | Selalu pakai `hermes desktop --skip-build` (`--force-build` hanya sesudah `hermes update`). |
| `second-brain` MCP gagal konek | Venv `second-brain-engine` pindah atau belum dibuat | Cek `~/Projects/github/npcmaul/second-brain-engine/.venv/bin/mcp-memory`, jalankan `./scripts/install.sh`, lalu uji `hermes -p coder mcp test second-brain`. |
| Kartu Kanban diam di `ready` | Dispatcher belum jalan | Jalankan `hermes kanban dispatch --max 1` atau `hermes gateway run`. |
| `cannot complete ... has no result or summary evidence` | Completion contract Kanban menolak penyelesaian tanpa bukti | Wajib sertakan `--result "<ringkasan bukti PASS>"`. |
| Chromium crash di Docker | `/dev/shm` terlalu kecil atau RAM penuh | Pastikan `docker_shm_size: 1g`, `container_memory: 3584`, dan OpenBot tidak berjalan bersamaan. |

---

## 14. Cheat Sheet Perintah Harian (`v0.23.6`)

```bash
# --- Sync & Verifikasi Repository hermes-coder ---
cd ~/Projects/github/npcmaul/hermes-coder
./scripts/install.sh
./scripts/smoke-test-benchmark.sh
./scripts/verify-hygiene.sh

# --- Profil & Second Brain MCP ---
hermes profile list
hermes profile show coder
hermes -p coder status
hermes -p coder mcp list
hermes -p coder mcp test second-brain

# --- Surface Kerja ---
hermes desktop --skip-build
hermes dashboard --skip-build
coder chat

# --- Kanban & Orkestrasi ---
hermes kanban boards
hermes kanban list
hermes kanban create "Judul tugas" --assignee coder --skill agy-coder-delegation --max-retries 3
hermes kanban dispatch --dry-run --max 1 --failure-limit 3
hermes kanban dispatch --max 1 --failure-limit 3
hermes kanban watch
hermes kanban complete <id> --result "Ringkasan + bukti verifikasi PASS"
hermes gateway run

# --- Verifikasi & Emergency Controls ---
hermes verify --detect-only --save
hermes verify
hermes pause
hermes resume
hermes security
hermes worktree
```
