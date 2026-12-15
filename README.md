<p align="center">
  <img src="https://lens.ribeiros.click/assets/icon-musgo.png" width="128" alt="SnapLens">
</p>

<h1 align="center">SnapLens</h1>

<p align="center">
  <strong>Capture, annotate, share. The Swiss Army knife of screenshots for macOS.</strong><br>
  Menu-bar app with annotations, on-device OCR, AI descriptions, screen recording and expiring links — no account, no sign-up.
</p>

<p align="center">
  <a href="https://github.com/ribeiros-click/snaplens/releases/latest/download/SnapLens.dmg"><strong>⬇️ Download SnapLens.dmg</strong></a> ·
  <a href="https://github.com/ribeiros-click/snaplens/releases/latest/download/SnapLens-Setup.exe"><strong>⬇️ Windows (SnapLens-Setup.exe)</strong></a> ·
  <a href="https://github.com/ribeiros-click/snaplens/releases/latest">Releases</a> ·
  <a href="https://lens.ribeiros.click/">Project website</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-15%2B-black" alt="macOS 15+">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT">
  <img src="https://img.shields.io/badge/price-free-green" alt="free">
</p>

---

<p align="center">
  <img src="https://lens.ribeiros.click/assets/img/overlay.png" width="720" alt="Capture overlay with annotations">
</p>

## Why SnapLens?

- **Anonymous screenshot** — select, annotate and copy without saving to the Library, backup or sync. Use the menu or ⌃⌥⇧P on Mac / Ctrl+Alt+Shift+P on Windows. The overlay only offers copying, and the clipboard is marked private.
- **Instant capture** — region or full screen, from the menu bar or a global shortcut. The screen freezes; you select, resize with handles, nudge with arrow keys.
- **Full annotation toolkit** — rectangle, ellipse, line, arrow, pen and text, seven colors, undo. All without leaving the capture.
- **100% on-device OCR** — extract text from any region with Apple's Vision framework. Nothing leaves your Mac. Results open in an editable window with offline translation to nine languages.
- **Search with Google Lens** — select anything on screen (a watch on someone's wrist in a photo, a lamp in a video call, a plant) and Google Lens opens in your browser with visually similar products and pages. The crop goes to the link server with a 1-hour expiry so Lens can fetch it.
- **AI descriptions** — describe an image with Claude, OpenAI, DeepSeek or any OpenAI-compatible endpoint (including local Ollama). Without a key, a native offline mode is used.
- **Screen recording** — MP4 (H.264) with system audio and/or microphone, with a timer in the menu bar.
- **Anonymous sharing** — one click uploads the image and copies a public link. Pick an expiry (1 hour to 30 days, or never), optionally **view-once** (self-destructs on first open). You get a **delete token** to remove the image from anywhere. No account, no key.
- **Library** — every screenshot, recording, copied text, OCR result and AI description in one searchable, exportable place. Shared items show link, expiry and a revoke button.
- **Private by default** — no telemetry, API keys in the Keychain, concealed clipboard content (password managers) is ignored.

## Share in one click

Click 🔗 and you're done: the link is generated and copied. A dialog shows the link and the **delete token** — keep it to remove the image later, or revoke from the Library. Expired links are deleted from the server automatically.

Hosted at [lens.ribeiros.click](https://lens.ribeiros.click/) — or point the app at your own server in Settings.

### Or save to your Google Drive

(OneDrive support is implemented but hidden for now — see `CloudDrive.visible` / `Cloud.Visible`.)

**Automatic backup:** Settings → Share → *Automatic library backup* copies every new screenshot, recording and text to the chosen Drive folder (one-way; deleting in the Library doesn't delete in the drive). *Upload library now* sends older items too.

Connect an account in Settings and the share dialog gains a **Save to** choice: the image goes to a `SnapLens` folder in your drive and gets a public view-only link. Differences from the SnapLens server: no view-once; expiry is enforced by the app itself (it deletes expired files when running), plus a real link expiry on OneDrive for work/school accounts. Revoking from the Library deletes the file. Google Drive uses the `drive.file` scope, so SnapLens can only see files it created.

<p align="center">
  <img src="https://lens.ribeiros.click/assets/img/biblioteca.png" width="720" alt="Library window">
</p>

## Languages

The app, the website and the demo video subtitles are available in **Portuguese (Brazil), English, Spanish, Italian and Simplified Chinese**. The app follows the system language by default; pick another one in Settings → Language. Website: [/](https://lens.ribeiros.click/) · [/en/](https://lens.ribeiros.click/en/) · [/es/](https://lens.ribeiros.click/es/) · [/it/](https://lens.ribeiros.click/it/) · [/zh/](https://lens.ribeiros.click/zh/).

## Demo video

A 79-second walkthrough with English narration and subtitles in the five languages: [watch on the website](https://lens.ribeiros.click/en/#video) · [MP4](https://lens.ribeiros.click/assets/video/snaplens-demo.mp4). It is assembled from the real UI with `Tools/make_video.sh` (frames via `SnapLens --video-frames`, narration via ElevenLabs or macOS `say`, subtitles generated from `Tools/narration.json`).

## Default shortcuts

| Action | Shortcut |
|---|---|
| Capture region | ⌥⌘P |
| Anonymous screenshot | ⌃⌥⇧P |
| Capture full screen | ⌃⌥F |
| OCR a region | ⌃⌥T |
| Describe with AI | ⌃⌥D |
| Search with Google Lens | ⌃⌥L |
| Start / stop recording | ⌃⌥R |
| Library | ⌃⌥H |
| In the overlay: copy · save · undo · cancel | ⏎ · ⌘S · ⌘Z · Esc |

All of them are configurable in Settings. The app warns you if another program already owns a shortcut.

## Windows

SnapLens also runs on **Windows 10 (2004+) and 11, x64** — same features, same link server, same five languages. It lives in the system tray (next to the clock); left-click opens the menu, double-click opens the Library.

1. Download **SnapLens-Setup.exe** (or the portable **SnapLens-windows-x64.zip**) from [Releases](https://github.com/ribeiros-click/snaplens/releases/latest).
2. The installer is per-user (no administrator needed). The build isn't code-signed yet: if SmartScreen warns, click **More info → Run anyway**.

| Action | Windows shortcut |
|---|---|
| Capture region | Ctrl+Alt+P |
| Anonymous screenshot | Ctrl+Alt+Shift+P |
| Capture full screen | Ctrl+Alt+F |
| OCR a region | Ctrl+Alt+T |
| Describe with AI | Ctrl+Alt+D |
| Search with Google Lens | Ctrl+Alt+L |
| Start / stop recording | Ctrl+Alt+R |
| Library | Ctrl+Alt+H |
| In the overlay: copy · save · undo · cancel | Enter / Ctrl+C · Ctrl+S · Ctrl+Z · Esc |

Differences from the Mac version: OCR uses the built-in **Windows OCR** engine (offline; it recognizes the languages installed in Windows); without an AI provider, “Describe” returns the OCR text; translation in the OCR window uses the configured AI provider (Windows has no offline translation API). API keys are stored in the Windows Credential Manager; data lives in `%APPDATA%\SnapLens` and the log in `%LOCALAPPDATA%\SnapLens\Logs`.

## Install (macOS)

1. Download [SnapLens.dmg](https://github.com/ribeiros-click/snaplens/releases/latest/download/SnapLens.dmg) (or grab it from [Releases](https://github.com/ribeiros-click/snaplens/releases/latest)).
2. Drag SnapLens to **Applications**.
3. The build is not notarized yet: on first launch, right-click → **Open**.
4. Allow **Screen Recording** (and Microphone, if you want it) in System Settings → Privacy & Security.

SnapLens turns on **Launch at login** the first time it runs from Applications. macOS may ask you to approve it in System Settings → General → Login Items; you can turn it off in SnapLens Settings.

Requires **macOS 15 (Sequoia) or later**, Apple Silicon.

## Privacy

OCR, translation and annotations happen on your Mac. An image only leaves the machine when you click share (to the link server) or “Describe with AI” (to the provider you configured). Links are public to anyone with the URL; you can delete them at any time with the token. Full policies (in Portuguese): [privacy](https://lens.ribeiros.click/politicas/privacidade.html), [terms](https://lens.ribeiros.click/politicas/termos.html), [security](https://lens.ribeiros.click/politicas/seguranca.html).

## For developers

Pure Swift (AppKit + SwiftUI), no third-party dependencies. ScreenCaptureKit for capture and recording, Vision for OCR, Translation for offline translation, Carbon hotkeys for global shortcuts.

```bash
./build.sh          # builds SnapLens.app (ICON=1|2|3|4 picks the icon; 4 = default)
./make_dmg.sh       # builds SnapLens.dmg (signed + notarized with a Developer ID certificate and NOTARY_PROFILE)
./make_appstore.sh  # builds SnapLens.pkg for the Mac App Store (needs certificates + profile)
SnapLens.app/Contents/MacOS/SnapLens --render-shots <dir>   # renders the website screenshots from the real UI
```

**Windows** (`windows/`): C# / .NET 8 WinForms, one dependency ([ScreenRecorderLib](https://github.com/sskodje/ScreenRecorderLib), Media Foundation, for recording). GDI capture, `Windows.Media.Ocr` for OCR, `RegisterHotKey` for global shortcuts. It reuses the app's `Localizable.strings` (embedded at build time).

```powershell
windows\build.ps1                 # self-contained build in windows\dist (+ SnapLens-Setup.exe if Inno Setup 6 is installed)
SnapLens.exe --render-ui <dir> en # renders the Settings, Library and Share windows to PNG
SnapLens.exe --ocr image.png      # OCR test (writes image.png.txt)
```

Pushing a `v*` tag runs `.github/workflows/windows.yml`, which builds on GitHub Actions and attaches the installer and zip to the release.

Tests: `swift test` (requires XCTest/full Xcode), or `bash Tools/test_core.sh` for storage/privacy and `bash Tools/test_recovery.sh` for watchdog, OAuth expiry and retry regressions with Command Line Tools only. Windows: `dotnet test windows/SnapLens.Tests`. The isolated PHP/SQLite HTTP tests run with `python3 server/tests/test_server.py` (`PHP_BIN` can select a PHP binary); they include simultaneous requests to view-once links.

Diagnostics: the app writes a trace to `~/Library/Logs/SnapLens/snaplens.log` (menu → Diagnóstico), including version/build, sleep/wake events and interface recovery. An expired Drive connection shows **Reconnect…** in Settings → Share; reconnecting preserves the chosen folder and resumes pending backup/sync. Temporary failures use a retry cooldown from 1 to 15 minutes; scheduled checks and new captures retry after that cooldown.

### OneDrive / Google Drive credentials

Builds need OAuth client IDs, read from environment variables (or `.secrets/cloud.env`, git-ignored, as `KEY=value` lines) by `build.sh` and `windows/build.ps1`, and from the repository secrets of the same names in GitHub Actions. Without them, the drives show as “not configured”; users can also paste their own IDs under Settings → OAuth credentials (advanced).

- `ONEDRIVE_CLIENT_ID` — [Microsoft Entra](https://entra.microsoft.com) → App registrations → New registration → *Accounts in any organizational directory and personal Microsoft accounts* → Authentication → Add platform → **Mobile and desktop applications** → redirect URI `http://localhost` → Allow public client flows: **Yes**. API permissions: Microsoft Graph delegated `Files.ReadWrite`, `offline_access`.
- `GOOGLE_API_KEY` — same Google Cloud project → enable the **Google Picker API** → Credentials → Create credentials → **API key**, restricted to the Google Picker API. Used only by the folder picker (Settings → Share → Folder → Choose…), which opens Google's own picker in the browser and grants access to the chosen folder while keeping the `drive.file` scope.
- `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` — [Google Cloud Console](https://console.cloud.google.com) → enable the **Google Drive API** → OAuth consent screen (External, scope `.../auth/drive.file`, publish to production) → Credentials → Create OAuth client ID → **Desktop app**. For desktop apps Google does not treat the secret as confidential; the login uses PKCE.

The login opens in the default browser and returns to a one-shot listener on `http://localhost:<random port>` (loopback only). Refresh tokens live in the Keychain / Windows Credential Manager.

### Link server

Plain PHP 8 + SQLite (`server/public_html`), self-hostable on shared hosting:

- `POST /api/upload` — multipart `file`, `expires` (seconds, 0 = never), `once` (`1` = view-once); rate-limited per IP → `{id, url, image_url, expires_at, delete_token}`
- `POST /api/delete` — `{id, token}`
- `GET /s/{id}` — share page · `GET /i/{id}` — raw image (`?dl=1` downloads)
- `/token` — find or delete an image by its delete token · `/contato` — contact form · `admin.php?key=…` — admin (token in `config.php`)

Deploy to Hostinger shared hosting: `./server/deploy.sh` (API token in `.hostinger/token` or `HOSTINGER_API_TOKEN`). On first run it creates `config.php` from the example.

## Author

Created by [José Ribeiro Junior](mailto:contato@ribeiros.click) · [contato@ribeiros.click](mailto:contato@ribeiros.click)

## License

[MIT](LICENSE)
