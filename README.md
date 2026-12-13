# FerriteMD

**A complete native macOS WYSIWYG Markdown reader & writer written in hand-crafted Apple Silicon (ARM64) Assembly — 66 KB total binary (`7.9 KB` machine code), ~8 ms startup, zero external dependencies.**

## Install via Homebrew (macOS Apple Silicon)

```bash
brew install vrtrhn/tap/ferritemd
```

Add **FerriteMD.app** to your Applications folder, Spotlight, and Finder **Open With → FerriteMD**:

```bash
ln -sf "$(brew --prefix ferritemd)/FerriteMD.app" /Applications/FerriteMD.app
```

Zero build dependencies (no Rust, no Node, no LLVM download)—assembles cleanly with macOS's built-in system assembler in **~2 seconds**.

```bash
ferritemd notes.md     # Open existing file (Read mode) or new file (Write mode)
ferritemd              # Open fresh Untitled.md in Write mode
```

Optional short alias in `~/.zshrc`:

```bash
alias md='ferritemd'
```

## Architecture & Size Comparison

Instead of bundling a 100–350 MB Electron runtime or megabytes of framework crates, FerriteMD's entire native core ([src/ferritemd.s](src/ferritemd.s)) is **~7.9 KB of ARM64 machine code** talking directly to Apple's `AppKit`, `WebKit`, `Foundation`, `libz`, and POSIX syscalls via `objc_msgSend` and AAPCS64.

| Metric | Typical Electron MD App | FerriteMD v1.0 |
| :--- | :--- | :--- |
| **Executable Size** | 80 – 350 MB | **66 KB** (`68,088 bytes`, `7.9 KB` ARM64 `__text`) |
| **Build Time** | Minutes | **~0.2 s** (`make`) |
| **Cold Launch** | 1,000 – 3,000 ms | **~8 ms** |
| **External Dependencies** | Hundreds | **0** (Apple system frameworks only) |
| **Subprocesses** | External helpers | **0** (in-process `NSOpenPanel`, `NSSavePanel`, `NSPasteboard`, `NSTimer`) |

## Features

- **Zero-Syntax WYSIWYG Editor (`⌘E`):** Opens existing files in clean **Read** mode and new/empty files in **Write** mode. Typing `# `, `## `, `### `, `> `, `- `, `1. `, `[] `, `---`, or ```` ```lang ```` transforms live into formatted blocks, interactive checkboxes, rules, and fenced code blocks.
- **Native Dark / Light Mode Toggle (`🌙 / ☀️` or `⇧⌘L`):** Switches both editor styling and native macOS window chrome (`NSAppearanceNameDarkAqua` / `NSAppearanceNameAqua`) instantaneously and persists your preference to `~/.local/share/ferritemd/theme`.
- **LaTeX Math → Native MathML:** Renders inline (`$E = mc^2$`) and display (`$$...$$`) equations (fractions, roots, integrals, summations, Greek letters, matrices) using WebKit's native MathML engine—zero KaTeX/MathJax fonts or JS libraries—and preserves original TeX losslessly on save.
- **Mermaid Flowcharts → Adaptive SVG:** Built-in layered DAG layout renders `flowchart TD/LR/BT/RL` and `graph` diagrams directly to theme-reactive SVG—zero Mermaid.js—and preserves raw source losslessly on save.
- **12+ Language Syntax Highlighting:** Rust, ARM64 Assembly, Python, JS/TS, Go, C/C++, Swift, Java, Bash/Zsh, SQL, JSON, YAML, TOML with tuned Light & Dark palettes.
- **YAML Frontmatter & GitHub Callouts:** Displays YAML frontmatter as clean metadata pills and styles `[!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]`, `[!CAUTION]` callout cards, round-tripping both losslessly on `⌘S`.
- **Live Disk Hot-Reload:** Native `0.25s` `NSTimer` `stat()` watcher hot-updates the document when edited externally (preserving scroll position), or shows a non-destructive conflict banner if you have unsaved edits.
- **All Standard Controls (`File ▾`):** New (`⌘N`), native `NSOpenPanel` (`⌘O`), Atomic Save (`⌘S`), native `NSSavePanel` (`⇧⌘S`), Export Standalone HTML (`⇧⌘E`), Reload (`⌘R`), Document Outline (`⇧⌘O`), Find (`⌘F`), Zoom (`⌘+`/`⌘-`/`⌥⌘0`), Insert Link (`⌘K`), and unsaved-changes Save/Discard/Cancel sheet.

## Security Model

- **Air-Gapped Ephemeral WebKit Sandbox:** Uses `WKWebsiteDataStore.nonPersistentDataStore` (zero cookies, cache, or disk persistence), `WKNavigationDelegate` locked strictly to `about:blank` / `#anchor` navigation, `WKUIDelegate` popup blocking, disabled swipe navigation, and strict CSP (`default-src 'none'; base-uri 'none'; object-src 'none'; frame-src 'none'`).
- **Pathless Capability IPC:** JavaScript communicates with the ARM64 host using 1-byte opcodes with **zero file path parameters**. All file paths originate strictly from CLI arguments or native macOS `NSOpenPanel`/`NSSavePanel` dialogs validated via `realpath` + `stat`.
- **Atomic `0600` Saves & Bounded I/O:** Enforces a strict 16 MiB cap on both reads and saves (and 4 MiB on clipboard), validates UTF-8 via `NSString`, and writes through a unique `O_EXCL` sibling temp file (`0600` or existing mode) + `fchmod` + `fsync` + atomic APFS `rename`.
- **XSS & Clipboard Hardening:** Raw HTML tags are escaped into harmless visible text; link/image URLs are entity-decoded and scheme-sanitized (blocking `javascript:`, `vbscript:`, `file:`, `data:text/html`, `data:image/svg+xml`); paste and drag-drop strip rich HTML to plain UTF-8 text via `NSPasteboard` (`public.utf8-plain-text`).

## Build from Source

```bash
make
./ferritemd demo.md
```

## Keyboard Shortcuts

| Action | Shortcut |
| :--- | :--- |
| Toggle Read / Write mode | `⌘E` |
| Toggle Dark / Light mode | `⇧⌘L` |
| Toggle Document Outline | `⇧⌘O` |
| New / Open / Reload | `⌘N` / `⌘O` / `⌘R` |
| Save / Save As / Export HTML | `⌘S` / `⇧⌘S` / `⇧⌘E` |
| Find in document | `⌘F` |
| Zoom In / Out / Reset | `⌘+` / `⌘-` / `⌥⌘0` |
| Heading 1 / 2 / 3 / Paragraph | `⌘1` / `⌘2` / `⌘3` / `⌘0` |
| Bold / Italic / Strikethrough / Link | `⌘B` / `⌘I` / `⇧⌘X` / `⌘K` |
| Exit code block into new paragraph | `⇧Enter` |
| Quit | `⌘Q` / `⌘W` |

## License

[MIT](LICENSE)
