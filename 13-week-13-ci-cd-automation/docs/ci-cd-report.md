# Laporan CI/CD — Week 13

## 1. Spesifikasi Workflow (`.github/workflows/flutter-ci.yml`)

- **Event pemicu:** `push` (`main`), `pull_request` (`main`), `workflow_dispatch`.
- **Permissions:** `contents: read` (minimum privilege).
- **Concurrency:** `cancel-in-progress: true` per workflow + ref untuk menghemat kuota runner saat ada push beruntun.
- **Artifact:** `android-builds` menyimpan `app-release.apk` dan `app-release.aab` selama 7 hari (`if-no-files-found: error`).

## 2. Catatan Run Workflow & Artefak (Terverifikasi di GitHub Actions)

| Field | Status |
|---|---|
| Commit SHA pemicu | `121e017089ad7de1974821ad0caa3617fbd6aaca` (`main`) |
| Status tab Actions | **Completed / Success** — [Run #49589464332](https://github.com/Minzizz/244107020079-mobile-course/actions/runs/49589464332) |
| Artefak `android-builds` | **Uploaded** (Artifact ID `16904152486`, ukuran `80.663.848` byte, berisi `app-release.apk` & `app-release.aab`) |

## 3. Kebijakan Rahasia & Konfigurasi

1. Keystore rilis, token Firebase, dan API key produksi **tidak pernah** dimasukkan ke repository maupun workflow PR.
2. Jika suatu saat workflow rilis otomatis diaktifkan, material signing disimpan di **GitHub Actions Secrets** dan didekode hanya saat job rilis berjalan tanpa mencetak nilai ke log.
3. URL environment publik (seperti `API_BASE_URL`) dipisahkan via `--dart-define`, bukan diperlakukan sebagai secret.
