---
title: FerriteMD v1.0
arch: Apple Silicon (ARM64)
engine: Hand-Crafted Assembly
license: MIT
---

# FerriteMD

> [!IMPORTANT]
> This entire native macOS Markdown reader & writer—**LaTeX Math**, **Mermaid Flowcharts**, **12+ Language Syntax Highlighting**, **YAML Frontmatter**, **GitHub Callouts**, **Interactive Outline (`⇧⌘O`)**, **Native Open/Save Panels**, and **Live Disk Hot-Reload**—runs from a **66 KB** pure Apple Silicon **ARM64 Assembly** binary (`7.9 KB` of machine code), with **zero dependencies, zero npm packages, and zero network access**.

## 1. Flowchart Rendering (Zero Mermaid.js)

```mermaid
flowchart LR
  A[Markdown File] --> B{ARM64 Core}
  B -->|TeX| C([Native MathML])
  B -->|Flowchart| D([Themed SVG])
  B -->|12+ Langs| E([Syntax Tokens])
  B -->|0.25s Watch| F[(Live Hot-Reload)]
```

## 2. LaTeX Math → Native MathML (Zero KaTeX / MathJax)

Inline math like $E = mc^2$ and $e^{i\pi} + 1 = 0$ renders alongside display equations without external fonts or libraries:

$$\int_0^\infty e^{-x^2}\,dx = \frac{\sqrt{\pi}}{2}, \qquad \sum_{n=1}^{\infty} \frac{1}{n^2} = \frac{\pi^2}{6}$$

$$I_2 = \begin{pmatrix} 1 & 0 \\ 0 & 1 \end{pmatrix}$$

> [!TIP]
> Press **⌘E** to edit live and **⌘S** to save—YAML frontmatter, `$math$`, `mermaid` diagrams, and `[!TIP]` callouts all round-trip **losslessly** back to clean Markdown.

## 3. Syntax Highlighting (Zero Highlight.js / Shiki)

```arm64
// Air-gapped WKWebView navigation block callback (4 instructions)
ldr x8, [x19, #16]   // block->invoke
mov x0, x19          // block ptr
mov x1, x21          // 1 = Allow about:blank, 0 = Cancel
blr x8
```

```rust
fn main() {
    let binary_kb = 66; // Hand-crafted ARM64 Mach-O (7.9 KB __text)
    println!("FerriteMD: ~{} KB total!", binary_kb);
}
```

## 4. Standard Native Controls & Live Reload

- [x] **Dark / Light Mode Toggle** — Click **🌙 / ☀️** or press **⇧⌘L** (syncs native macOS titlebar)
- [x] **Outline Sidebar** — Click **☰** or press **⇧⌘O** to jump between headings
- [x] **Native Panels** — `NSOpenPanel` (`⌘O`), `NSSavePanel` (`⇧⌘S`), Export Standalone HTML (`⇧⌘E`)
- [ ] **Live Disk Watch** — Edit this file externally to see instant `↻ Synced` hot-reload

| Metric | FerriteMD v1.0 | Typical Electron MD App |
| :--- | :---: | ---: |
| Binary Size | `66 KB` | `80,000 – 350,000 KB` |
| Build Time | `~0.2 s` | Minutes |
| Cold Launch | `~8 ms` | `1,000 – 3,000 ms` |
| External Dependencies | `0` | `500+ packages` |

## 5. Air-Gapped Security Self-Check

Raw HTML is neutralized into harmless visible text: <script>alert("xss")</script>

Prose referencing `file: notes.md` or `javascript:` stays intact, while dangerous link schemes are blocked.
