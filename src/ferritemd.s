// ============================================================================
// FerriteMD v1.0.0 — Pure Apple Silicon (ARM64) Assembly Native macOS App
//
// Zero Rust, zero C runtime bloat, zero external dependencies, zero subprocesses.
// Hand-crafted ARM64 Mach-O talking directly to Apple AppKit, WebKit,
// Foundation, libz, & POSIX syscalls via objc_msgSend & AAPCS64.
// ============================================================================

.macro LOAD_ADDR reg, sym
    adrp \reg, \sym@PAGE
    add  \reg, \reg, \sym@PAGEOFF
.endm

// macOS ARM64 ABI constants (verified against MacOSX SDK)
.equ MAX_FILE_BYTES,      16777216  // 16 MiB DoS cap (read & save)
.equ MAX_CLIP_BYTES,      4194304   // 4 MiB clipboard cap
.equ STAT_SIZE,           144
.equ OFF_ST_MODE,         4
.equ OFF_ST_MTIME_SEC,    48
.equ OFF_ST_MTIME_NSEC,   56
.equ OFF_ST_SIZE,         96
.equ S_IFMT,              0xf000
.equ S_IFDIR,             0x4000
.equ S_IFREG,             0x8000
.equ O_RDONLY,            0x0
.equ O_RDONLY_NONBLOCK,   0x4       // O_RDONLY | O_NONBLOCK (prevents FIFO hang)
.equ O_WRONLY_CREAT_EXCL, 0xa01     // O_WRONLY | O_CREAT | O_EXCL
.equ NS_WIN_STYLE,        15        // Titled | Closable | Miniaturizable | Resizable
.equ NS_BACKING_BUF,      2         // NSBackingStoreBuffered
.equ NS_AUTORESIZE_WH,    18        // NSViewWidthSizable | NSViewHeightSizable
.equ NS_UTF8_ENC,         4         // NSUTF8StringEncoding

// ============================================================================
// Embedded zlib-compressed UI + Markdown/MathML/Mermaid/Syntax engine payload
// ============================================================================
.include "src/ui_blob.inc"

// ============================================================================
// Read-only strings & Objective-C selectors
// ============================================================================
.section __TEXT,__cstring,cstring_literals

_str_version:       .asciz "ferritemd 1.0.0\n"
_str_help:          .asciz "FerriteMD 1.0.0 — Pure ARM64 Assembly Native macOS Markdown Reader & Writer\nUsage:\n  ferritemd [path/to/file.md]\n  ferritemd --version\n  ferritemd --help\n"
_str_usage_err:     .asciz "Usage: ferritemd [path/to/file.md]\n"
_str_err_path:      .asciz "Error: Invalid path or directory target.\n"
_str_err_read:      .asciz "Error: Cannot read file (must be UTF-8 and <= 16 MiB).\n"
_str_flag_v:        .asciz "-V"
_str_flag_version:  .asciz "--version"
_str_flag_h:        .asciz "-h"
_str_flag_help:     .asciz "--help"
_str_psn_prefix:    .asciz "-psn_"
_str_untitled:      .asciz "Untitled.md"
_str_dot:           .asciz "."
_str_slash:         .asciz "/"
_str_title_sep:     .asciz " — FerriteMD"
_str_bullet:        .asciz "● "
_str_about_blank:   .asciz "about:blank"
_str_about_hash:    .asciz "about:blank#"
_str_dark:          .asciz "dark"
_str_light:         .asciz "light"
_str_dark_word:     .asciz "Dark"
_str_home_env:      .asciz "HOME"
_str_cfg_local:     .asciz "/.local"
_str_cfg_share:     .asciz "/.local/share"
_str_cfg_app:       .asciz "/.local/share/ferritemd"
_str_cfg_theme:     .asciz "/.local/share/ferritemd/theme"
_str_tmp_mid:       .asciz ".fmd."
_str_tmp_ext:       .asciz ".tmp"
_str_html_ext:      .asciz ".html"
_str_err_save:      .asciz "Atomic save failed"
_str_err_open:      .asciz "Open failed (must be UTF-8 <= 16 MiB)"
_str_toast_export:  .asciz "window.__showToast('Exported standalone HTML ✓');"
_str_toast_reload:  .asciz "window.__showToast('Reloaded from disk');"
_str_toast_exp_err: .asciz "window.__showToast('HTML export failed');"
_str_js_conflict:   .asciz "window.__onDiskConflict&&window.__onDiskConflict();"
_str_js_req_quit:   .asciz "window.__requestAction&&window.__requestAction('quit');"
_str_js_boot_1:     .asciz "window.__boot('"
_str_js_load_1:     .asciz "window.__loadB64('"
_str_js_hot_1:      .asciz "window.__hotReloadB64('"
_str_js_paste_1:    .asciz "window.__insertPasteB64('"
_str_js_save_ok:    .asciz "window.__onSaveResult(1,'"
_str_js_save_err:   .asciz "window.__onSaveResult(0,'"
_str_js_toast_1:    .asciz "window.__showToastB64('"
_str_js_q_comma_q:  .asciz "','"
_str_js_q_comma:    .asciz "',"
_str_js_comma:      .asciz ","
_str_js_comma_q:    .asciz ",'"
_str_js_q_end:      .asciz "');"
_str_js_end:        .asciz ");"
_str_0:             .asciz "0"
_str_1:             .asciz "1"

// Objective-C class names
_cls_NSObject:      .asciz "NSObject"
_cls_NSString:      .asciz "NSString"
_cls_NSData:        .asciz "NSData"
_cls_NSURL:         .asciz "NSURL"
_cls_NSApp:         .asciz "NSApplication"
_cls_NSWindow:      .asciz "NSWindow"
_cls_NSAppearance:  .asciz "NSAppearance"
_cls_NSPasteboard:  .asciz "NSPasteboard"
_cls_NSOpenPanel:   .asciz "NSOpenPanel"
_cls_NSSavePanel:   .asciz "NSSavePanel"
_cls_NSTimer:       .asciz "NSTimer"
_cls_WKWebView:     .asciz "WKWebView"
_cls_WKConfig:      .asciz "WKWebViewConfiguration"
_cls_WKDataStore:   .asciz "WKWebsiteDataStore"
_cls_FerriteDel:    .asciz "FerriteDelegate"

// Objective-C identifiers & appearance names
_str_ipc_name:      .asciz "ferrite"
_str_pb_utf8:       .asciz "public.utf8-plain-text"
_str_app_dark:      .asciz "NSAppearanceNameDarkAqua"
_str_app_light:     .asciz "NSAppearanceNameAqua"
_str_open_title:    .asciz "Open Markdown File"
_str_save_title:    .asciz "Save Markdown File"
_str_export_title:  .asciz "Export Standalone HTML"

// Objective-C method type encodings
_typ_ipc:           .asciz "v@:@@"
_typ_nav:           .asciz "v@:@@@?"
_typ_popup:         .asciz "@@:@@@@"
_typ_bool1:         .asciz "B@:@"
_typ_bool2:         .asciz "B@:@@"
_typ_void1:         .asciz "v@:@"

// Objective-C selector names
_sel_alloc:         .asciz "alloc"
_sel_init:          .asciz "init"
_sel_release:       .asciz "release"
_sel_strUTF8:       .asciz "stringWithUTF8String:"
_sel_initBytesEnc:  .asciz "initWithBytes:length:encoding:"
_sel_UTF8String:    .asciz "UTF8String"
_sel_dataNoCopy:    .asciz "dataWithBytesNoCopy:length:freeWhenDone:"
_sel_b64Str:        .asciz "base64EncodedStringWithOptions:"
_sel_fileURL:       .asciz "fileURLWithPath:"
_sel_sharedApp:     .asciz "sharedApplication"
_sel_setActPol:     .asciz "setActivationPolicy:"
_sel_setDelegate:   .asciz "setDelegate:"
_sel_actIgnore:     .asciz "activateIgnoringOtherApps:"
_sel_run:           .asciz "run"
_sel_terminate:     .asciz "terminate:"
_sel_effApp:        .asciz "effectiveAppearance"
_sel_name:          .asciz "name"
_sel_appNamed:      .asciz "appearanceNamed:"
_sel_setApp:        .asciz "setAppearance:"
_sel_initWin:       .asciz "initWithContentRect:styleMask:backing:defer:"
_sel_center:        .asciz "center"
_sel_setTitle:      .asciz "setTitle:"
_sel_contentView:   .asciz "contentView"
_sel_addSubview:    .asciz "addSubview:"
_sel_makeKey:       .asciz "makeKeyAndOrderFront:"
_sel_nonPersist:    .asciz "nonPersistentDataStore"
_sel_setDataStore:  .asciz "setWebsiteDataStore:"
_sel_ucc:           .asciz "userContentController"
_sel_addMsgHdlr:    .asciz "addScriptMessageHandler:name:"
_sel_initWV:        .asciz "initWithFrame:configuration:"
_sel_setAutoresize: .asciz "setAutoresizingMask:"
_sel_setBackFwd:    .asciz "setAllowsBackForwardNavigationGestures:"
_sel_setNavDel:     .asciz "setNavigationDelegate:"
_sel_setUIDel:      .asciz "setUIDelegate:"
_sel_loadHTML:      .asciz "loadHTMLString:baseURL:"
_sel_evalJS:        .asciz "evaluateJavaScript:completionHandler:"
_sel_body:          .asciz "body"
_sel_request:       .asciz "request"
_sel_URL:           .asciz "URL"
_sel_absStr:        .asciz "absoluteString"
_sel_path:          .asciz "path"
_sel_genPB:         .asciz "generalPasteboard"
_sel_clearPB:       .asciz "clearContents"
_sel_setStrType:    .asciz "setString:forType:"
_sel_strForType:    .asciz "stringForType:"
_sel_openPanel:     .asciz "openPanel"
_sel_savePanel:     .asciz "savePanel"
_sel_canFiles:      .asciz "setCanChooseFiles:"
_sel_canDirs:       .asciz "setCanChooseDirectories:"
_sel_allowMulti:    .asciz "setAllowsMultipleSelection:"
_sel_setPrompt:     .asciz "setMessage:"
_sel_setDirURL:     .asciz "setDirectoryURL:"
_sel_setNameField:  .asciz "setNameFieldStringValue:"
_sel_runModal:      .asciz "runModal"
_sel_schedTimer:    .asciz "scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:"
_sel_didRecvMsg:    .asciz "userContentController:didReceiveScriptMessage:"
_sel_navPolicy:     .asciz "webView:decidePolicyForNavigationAction:decisionHandler:"
_sel_createWV:      .asciz "webView:createWebViewWithConfiguration:forNavigationAction:windowFeatures:"
_sel_winShouldCls:  .asciz "windowShouldClose:"
_sel_appTermLast:   .asciz "applicationShouldTerminateAfterLastWindowClosed:"
_sel_appOpenFile:   .asciz "application:openFile:"
_sel_onWatchTick:   .asciz "onWatchTick:"

// ============================================================================
// Floating-point constants (window frame & 0.25s live-watch timer)
// ============================================================================
.section __TEXT,__const
.p2align 3
_f_zero:        .double 0.0
_f_120:         .double 120.0
_f_980:         .double 980.0
_f_760:         .double 760.0
_f_watch_iv:    .double 0.25

// ============================================================================
// Global state (.bss)
// ============================================================================
.section __DATA,__bss
.p2align 3
_g_app:          .quad 0
_g_win:          .quad 0
_g_wv:           .quad 0
_g_delegate:     .quad 0
_g_dirty:        .quad 0
_g_has_path:     .quad 0
_g_start_write:  .quad 0
_g_is_dark:      .quad 0
_g_watch_sec:    .quad 0
_g_watch_nsec:   .quad 0
_g_watch_size:   .quad 0
_g_tmp_seq:      .quad 0
_g_init_md:      .quad 0
_g_init_md_len:  .quad 0
_g_booted:       .quad 0
_g_target_path:  .space 1024
_g_file_label:   .space 256

// ============================================================================
// Executable ARM64 Code
// ============================================================================
.section __TEXT,__text,regular,pure_instructions
.p2align 2

// ----------------------------------------------------------------------------
// _msg0(x0 = obj, x1 = sel_cstr) -> x0
// _msg1(x0 = obj, x1 = sel_cstr, x2 = a1) -> x0
// _msg2(x0 = obj, x1 = sel_cstr, x2 = a1, x3 = a2) -> x0
// _msg3(x0 = obj, x1 = sel_cstr, x2 = a1, x3 = a2, x4 = a3) -> x0
// ----------------------------------------------------------------------------
_msg0:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp
    mov x19, x0
    mov x0, x1
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    bl _objc_msgSend
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

_msg1:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x29, sp
    mov x19, x0
    mov x20, x2
    mov x0, x1
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    mov x2, x20
    bl _objc_msgSend
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

_msg2:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    str x21, [sp, #32]
    mov x29, sp
    mov x19, x0
    mov x20, x2
    mov x21, x3
    mov x0, x1
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    mov x2, x20
    mov x3, x21
    bl _objc_msgSend
    ldr x21, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

_msg3:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    mov x29, sp
    mov x19, x0
    mov x20, x2
    mov x21, x3
    mov x22, x4
    mov x0, x1
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    mov x2, x20
    mov x3, x21
    mov x4, x22
    bl _objc_msgSend
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// ----------------------------------------------------------------------------
// _nsstr(x0 = cstr) -> x0 = NSString*
// ----------------------------------------------------------------------------
_nsstr:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp
    mov x19, x0
    LOAD_ADDR x0, _cls_NSString
    bl _objc_getClass
    LOAD_ADDR x1, _sel_strUTF8
    mov x2, x19
    bl _msg1
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _b64_cstr(x0 = bytes, x1 = len) -> x0 = const char* (autoreleased Base64)
// ----------------------------------------------------------------------------
_b64_cstr:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x29, sp
    mov x19, x0
    mov x20, x1
    LOAD_ADDR x0, _cls_NSData
    bl _objc_getClass
    LOAD_ADDR x1, _sel_dataNoCopy
    mov x2, x19
    mov x3, x20
    mov x4, #0                      // freeWhenDone: NO
    bl _msg3
    LOAD_ADDR x1, _sel_b64Str
    mov x2, #0
    bl _msg1
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _eval_js(x0 = cstr_js)
// ----------------------------------------------------------------------------
_eval_js:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp
    bl _nsstr
    mov x19, x0
    LOAD_ADDR x8, _g_wv
    ldr x0, [x8]
    cbz x0, 1f
    LOAD_ADDR x1, _sel_evalJS
    mov x2, x19
    mov x3, #0
    bl _msg2
1:
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _u64_to_dec(x0 = val, x1 = dst) -> x0 = end_ptr (writes NUL-terminated decimal)
// ----------------------------------------------------------------------------
_u64_to_dec:
    sub sp, sp, #32
    mov x6, sp
    mov x2, x6
    mov x3, #10
    cbnz x0, 1f
    mov w4, #'0'
    strb w4, [x1], #1
    strb wzr, [x1]
    mov x0, x1
    add sp, sp, #32
    ret
1:
    udiv x4, x0, x3
    msub x5, x4, x3, x0
    add w5, w5, #'0'
    strb w5, [x2], #1
    mov x0, x4
    cbnz x0, 1b
2:
    sub x2, x2, #1
    ldrb w4, [x2]
    strb w4, [x1], #1
    cmp x2, x6
    b.hi 2b
    strb wzr, [x1]
    mov x0, x1
    add sp, sp, #32
    ret

// ----------------------------------------------------------------------------
// _append_cstr(x0 = dst_cursor, x1 = src_cstr) -> x0 = new_cursor
// ----------------------------------------------------------------------------
_append_cstr:
1:
    ldrb w2, [x1], #1
    cbz w2, 2f
    strb w2, [x0], #1
    b 1b
2:
    strb wzr, [x0]
    ret

// ----------------------------------------------------------------------------
// _set_label_from_path(x0 = path_cstr) -> copies basename into _g_file_label
// ----------------------------------------------------------------------------
_set_label_from_path:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp
    mov x19, x0
    mov w1, #'/'
    bl _strrchr
    cbz x0, 1f
    add x19, x0, #1
1:
    LOAD_ADDR x0, _g_file_label
    mov x1, x19
    mov x2, #255
    bl _strncpy
    LOAD_ADDR x0, _g_file_label
    strb wzr, [x0, #255]
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _set_win_title() -> "[● ]<label> — FerriteMD"
// ----------------------------------------------------------------------------
_set_win_title:
    stp x29, x30, [sp, #-352]!
    mov x29, sp
    add x0, sp, #32                 // 320-byte title buffer
    LOAD_ADDR x8, _g_dirty
    ldr x9, [x8]
    cbz x9, 1f
    LOAD_ADDR x1, _str_bullet
    bl _append_cstr
1:
    LOAD_ADDR x1, _g_file_label
    bl _append_cstr
    LOAD_ADDR x1, _str_title_sep
    bl _append_cstr
    add x0, sp, #32
    bl _nsstr
    mov x2, x0
    LOAD_ADDR x8, _g_win
    ldr x0, [x8]
    cbz x0, 2f
    LOAD_ADDR x1, _sel_setTitle
    bl _msg1
2:
    ldp x29, x30, [sp], #352
    ret

// ----------------------------------------------------------------------------
// _apply_win_appearance(x0 = is_dark)
// ----------------------------------------------------------------------------
_apply_win_appearance:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp
    mov x19, x0
    cbnz x19, 1f
    LOAD_ADDR x0, _str_app_light
    b 2f
1:
    LOAD_ADDR x0, _str_app_dark
2:
    bl _nsstr
    mov x19, x0
    LOAD_ADDR x0, _cls_NSAppearance
    bl _objc_getClass
    LOAD_ADDR x1, _sel_appNamed
    mov x2, x19
    bl _msg1
    mov x2, x0
    LOAD_ADDR x8, _g_win
    ldr x0, [x8]
    cbz x0, 3f
    LOAD_ADDR x1, _sel_setApp
    bl _msg1
3:
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _update_watch_stamp() -> snapshots stat(_g_target_path) into _g_watch_*
// ----------------------------------------------------------------------------
_update_watch_stamp:
    stp x29, x30, [sp, #-176]!
    mov x29, sp
    LOAD_ADDR x8, _g_has_path
    ldr x9, [x8]
    cbz x9, 2f
    LOAD_ADDR x0, _g_target_path
    add x1, sp, #16
    bl _stat
    cbnz w0, 2f
    ldr x1, [sp, #16 + OFF_ST_MTIME_SEC]
    ldr x2, [sp, #16 + OFF_ST_MTIME_NSEC]
    ldr x3, [sp, #16 + OFF_ST_SIZE]
    LOAD_ADDR x8, _g_watch_sec
    str x1, [x8]
    LOAD_ADDR x8, _g_watch_nsec
    str x2, [x8]
    LOAD_ADDR x8, _g_watch_size
    str x3, [x8]
2:
    ldp x29, x30, [sp], #176
    ret

// ----------------------------------------------------------------------------
// _resolve_path(x0 = raw_path, x1 = out_1024) -> x0 = 0 (ok) | -1 (err)
// Canonicalizes parent dir via realpath, joins basename, rejects directories.
// ----------------------------------------------------------------------------
_resolve_path:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    mov x29, sp
    sub sp, sp, #2304               // [0..1024]=parent, [1024..2048]=canon, [2048..2208]=stat

    mov x19, x0                     // raw_path
    mov x20, x1                     // out_1024
    cbz x19, Lres_err
    ldrb w8, [x19]
    cbz w8, Lres_err

    // Find last '/'
    mov x0, x19
    mov w1, #'/'
    bl _strrchr
    cbz x0, Lres_no_slash

    add x21, x0, #1                 // basename
    ldrb w8, [x21]
    cbz w8, Lres_err               // trailing '/' (directory)

    sub x22, x0, x19                // parent len
    cbnz x22, Lres_copy_parent
    // Root "/"
    mov x0, sp
    LOAD_ADDR x1, _str_slash
    bl _append_cstr
    b Lres_canon

Lres_copy_parent:
    cmp x22, #1020
    b.hs Lres_err
    mov x0, sp
    mov x1, x19
    mov x2, x22
    bl _memcpy
    add x8, sp, x22
    strb wzr, [x8]
    b Lres_canon

Lres_no_slash:
    mov x21, x19                    // basename = raw_path
    mov x0, sp
    LOAD_ADDR x1, _str_dot
    bl _append_cstr

Lres_canon:
    mov x0, sp
    add x1, sp, #1024
    bl _realpath$DARWIN_EXTSN
    cbz x0, Lres_err

    // Verify combined length < 1022
    add x0, sp, #1024
    bl _strlen
    mov x22, x0
    mov x0, x21
    bl _strlen
    add x8, x22, x0
    add x8, x8, #2
    cmp x8, #1023
    b.hs Lres_err

    // Join canon_parent + "/" + basename into x20
    mov x0, x20
    add x1, sp, #1024
    bl _append_cstr
    // Avoid double '//' when parent is "/"
    cmp x22, #1
    b.ne Lres_add_slash
    ldrb w8, [sp, #1024]
    cmp w8, #'/'
    b.eq Lres_add_base
Lres_add_slash:
    LOAD_ADDR x1, _str_slash
    bl _append_cstr
Lres_add_base:
    mov x1, x21
    bl _append_cstr

    // Reject if target exists and is NOT a regular file (blocks dirs, FIFOs, devices, sockets)
    mov x0, x20
    add x1, sp, #2048
    bl _stat
    cbnz w0, Lres_ok               // non-existent new file is allowed!
    ldrh w8, [sp, #2048 + OFF_ST_MODE]
    and w8, w8, #S_IFMT
    cmp w8, #S_IFREG
    b.ne Lres_err

Lres_ok:
    mov x0, #0
    b Lres_done
Lres_err:
    mov x0, #-1
Lres_done:
    add sp, sp, #2304
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// ----------------------------------------------------------------------------
// _read_file_bounded(x0 = path, x1 = &out_ptr, x2 = &out_len, x3 = &out_write)
// -> x0 = 0 (ok) | -1 (err). Enforces <= 16 MiB & valid UTF-8.
// ----------------------------------------------------------------------------
_read_file_bounded:
    stp x29, x30, [sp, #-80]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x23, x24, [sp, #48]
    stp x25, x26, [sp, #64]
    mov x29, sp
    sub sp, sp, #160                // struct stat

    mov x19, x0                     // path
    mov x20, x1                     // &out_ptr
    mov x21, x2                     // &out_len
    mov x22, x3                     // &out_write

    // Open non-blocking FIRST, then fstat(fd) — eliminates stat-to-open TOCTOU & FIFO hangs
    mov x0, x19
    mov w1, #O_RDONLY_NONBLOCK
    bl _open
    cmp w0, #0
    b.lt Lrd_open_failed
    mov w24, w0                     // fd

    mov w0, w24
    mov x1, sp
    bl _fstat
    cbnz w0, Lrd_close_err

    // Require regular file (S_IFREG) — rejects dirs, FIFOs, /dev/*, sockets
    ldrh w8, [sp, #OFF_ST_MODE]
    and w8, w8, #S_IFMT
    cmp w8, #S_IFREG
    b.ne Lrd_close_err

    // Enforce 16 MiB DoS cap
    ldr x23, [sp, #OFF_ST_SIZE]     // size
    movz x8, #0x0000
    movk x8, #0x0100, lsl #16       // 16777216
    cmp x23, x8
    b.hi Lrd_close_err

    add x0, x23, #1
    bl _malloc
    cbz x0, Lrd_close_err
    mov x25, x0                     // buf

    mov x26, #0                     // bytes read
Lrd_loop:
    cmp x26, x23
    b.hs Lrd_eof
    mov w0, w24
    add x1, x25, x26
    sub x2, x23, x26
    bl _read
    cmp x0, #0
    b.lt Lrd_free_err
    cbz x0, Lrd_eof
    add x26, x26, x0
    b Lrd_loop

Lrd_open_failed:
    // If file simply does not exist (stat fails), allow opening as new empty file in Write mode
    mov x0, x19
    mov x1, sp
    bl _stat
    cbnz w0, Lrd_missing
    b Lrd_err

Lrd_eof:
    mov w0, w24
    bl _close
    strb wzr, [x25, x26]

    // Validate UTF-8 via [[NSString alloc] initWithBytes:buf length:len encoding:NSUTF8StringEncoding]
    cbz x26, Lrd_utf8_ok
    LOAD_ADDR x0, _cls_NSString
    bl _objc_getClass
    LOAD_ADDR x1, _sel_alloc
    bl _msg0
    LOAD_ADDR x1, _sel_initBytesEnc
    mov x2, x25
    mov x3, x26
    mov x4, #NS_UTF8_ENC
    bl _msg3
    cbz x0, Lrd_bad_utf8
    LOAD_ADDR x1, _sel_release
    bl _msg0

Lrd_utf8_ok:
    // Determine start_write (1 if empty or whitespace-only, else 0)
    mov x8, #1
    mov x9, #0
Lrd_ws:
    cmp x9, x26
    b.hs Lrd_ws_done
    ldrb w10, [x25, x9]
    cmp w10, #' '
    b.le Lrd_ws_next
    mov x8, #0
    b Lrd_ws_done
Lrd_ws_next:
    add x9, x9, #1
    b Lrd_ws
Lrd_ws_done:
    str x25, [x20]
    str x26, [x21]
    str x8, [x22]
    mov x0, #0
    b Lrd_ret

Lrd_missing:
    mov x0, #1
    bl _malloc
    cbz x0, Lrd_err
    strb wzr, [x0]
    str x0, [x20]
    str xzr, [x21]
    mov x8, #1
    str x8, [x22]
    mov x0, #0
    b Lrd_ret

Lrd_free_err:
    mov w0, w24
    bl _close
Lrd_bad_utf8:
    mov x0, x25
    bl _free
    b Lrd_err
Lrd_close_err:
    mov w0, w24
    bl _close
Lrd_err:
    mov x0, #-1
Lrd_ret:
    add sp, sp, #160
    ldp x25, x26, [sp, #64]
    ldp x23, x24, [sp, #48]
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #80
    ret

// ----------------------------------------------------------------------------
// _atomic_save(x0 = target_path, x1 = data, x2 = len) -> x0 = 0 (ok) | -1 (err)
// Unique O_EXCL sibling temp file (0600 or existing mode) + write + fsync + rename
// ----------------------------------------------------------------------------
_atomic_save:
    stp x29, x30, [sp, #-80]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x23, x24, [sp, #48]
    stp x25, x26, [sp, #64]
    mov x29, sp
    sub sp, sp, #1280               // [0..16]=variadic slot, [16..176]=stat, [176..1264]=tmp_path

    mov x19, x0                     // target_path
    mov x20, x1                     // data
    mov x21, x2                     // len

    // Enforce 16 MiB save DoS cap
    movz x8, #0x0000
    movk x8, #0x0100, lsl #16
    cmp x21, x8
    b.hi Lsav_err

    // Mode: existing mode & 0777, else 0600 (0x180)
    mov w22, #0x180
    mov x0, x19
    add x1, sp, #16
    bl _stat
    cbnz w0, Lsav_mktemp
    ldrh w8, [sp, #16 + OFF_ST_MODE]
    and w22, w8, #0x1ff

Lsav_mktemp:
    // Build sibling tmp_path: <dir>/.<base>.fmd.<pid>.<seq>.tmp
    mov x0, x19
    mov w1, #'/'
    bl _strrchr
    add x23, sp, #176               // tmp_path cursor
    cbz x0, Lsav_no_dir
    sub x24, x0, x19                // dir_len
    add x25, x0, #1                 // base
    cmp x24, #900
    b.hs Lsav_err
    mov x0, x23
    mov x1, x19
    add x2, x24, #1                 // include '/'
    bl _memcpy
    add x23, x23, x24
    add x23, x23, #1
    b Lsav_dot
Lsav_no_dir:
    mov x25, x19
Lsav_dot:
    mov w8, #'.'
    strb w8, [x23], #1
    mov x0, x23
    mov x1, x25
    bl _append_cstr
    LOAD_ADDR x1, _str_tmp_mid
    bl _append_cstr
    mov x23, x0
    bl _getpid
    sxtw x0, w0
    mov x1, x23
    bl _u64_to_dec
    mov w8, #'.'
    strb w8, [x0], #1
    mov x23, x0
    LOAD_ADDR x8, _g_tmp_seq
    ldr x0, [x8]
    add x9, x0, #1
    str x9, [x8]
    mov x1, x23
    bl _u64_to_dec
    LOAD_ADDR x1, _str_tmp_ext
    bl _append_cstr

    // Open temp file with O_WRONLY|O_CREAT|O_EXCL, variadic mode on [sp]
    str x22, [sp]
    add x0, sp, #176
    mov w1, #O_WRONLY_CREAT_EXCL
    bl _open
    cmp w0, #0
    b.lt Lsav_err
    mov w24, w0                     // fd

    // Enforce exact permissions (bypass umask quirks)
    mov w0, w24
    mov w1, w22
    bl _fchmod

    // Write full buffer
    mov x25, #0
Lsav_wloop:
    cmp x25, x21
    b.hs Lsav_sync
    mov w0, w24
    add x1, x20, x25
    sub x2, x21, x25
    bl _write
    cmp x0, #0
    b.le Lsav_unlink_err
    add x25, x25, x0
    b Lsav_wloop

Lsav_sync:
    mov w0, w24
    bl _fsync
    cbnz w0, Lsav_unlink_err
    mov w0, w24
    bl _close
    cbnz w0, Lsav_unlink_only

    add x0, sp, #176
    mov x1, x19
    bl _rename
    cbnz w0, Lsav_unlink_only

    mov x0, #0
    b Lsav_ret

Lsav_unlink_err:
    mov w0, w24
    bl _close
Lsav_unlink_only:
    add x0, sp, #176
    bl _unlink
Lsav_err:
    mov x0, #-1
Lsav_ret:
    add sp, sp, #1280
    ldp x25, x26, [sp, #64]
    ldp x23, x24, [sp, #48]
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #80
    ret

// ----------------------------------------------------------------------------
// _load_saved_theme() -> x0 = 1 (dark), 0 (light), -1 (none)
// ----------------------------------------------------------------------------
_load_saved_theme:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp
    sub sp, sp, #544                // [0..512]=path, [512..544]=buf

    LOAD_ADDR x0, _str_home_env
    bl _getenv
    cbz x0, Lth_none
    mov x19, x0
    bl _strlen
    cmp x0, #450
    b.hs Lth_none

    mov x0, sp
    mov x1, x19
    bl _append_cstr
    LOAD_ADDR x1, _str_cfg_theme
    bl _append_cstr

    mov x0, sp
    mov w1, #O_RDONLY
    bl _open
    cmp w0, #0
    b.lt Lth_none
    mov w19, w0
    add x1, sp, #512
    mov x2, #16
    bl _read
    mov x9, x0
    mov w0, w19
    bl _close
    cmp x9, #4
    b.lt Lth_none

    add x0, sp, #512
    LOAD_ADDR x1, _str_dark
    mov x2, #4
    bl _strncmp
    cbz w0, Lth_dark
    add x0, sp, #512
    LOAD_ADDR x1, _str_light
    mov x2, #5
    bl _strncmp
    cbz w0, Lth_light
Lth_none:
    mov x0, #-1
    b Lth_done
Lth_dark:
    mov x0, #1
    b Lth_done
Lth_light:
    mov x0, #0
Lth_done:
    add sp, sp, #544
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _persist_theme(x0 = is_dark)
// ----------------------------------------------------------------------------
_persist_theme:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x29, sp
    sub sp, sp, #528

    mov x19, x0                     // is_dark
    LOAD_ADDR x0, _str_home_env
    bl _getenv
    cbz x0, Lpt_done
    mov x20, x0
    bl _strlen
    cmp x0, #450
    b.hs Lpt_done

    // mkdir ~/.local, ~/.local/share, ~/.local/share/ferritemd (0700)
    mov x0, sp
    mov x1, x20
    bl _append_cstr
    LOAD_ADDR x1, _str_cfg_local
    bl _append_cstr
    mov x0, sp
    mov w1, #0x1c0                  // 0700
    bl _mkdir

    mov x0, sp
    mov x1, x20
    bl _append_cstr
    LOAD_ADDR x1, _str_cfg_share
    bl _append_cstr
    mov x0, sp
    mov w1, #0x1c0
    bl _mkdir

    mov x0, sp
    mov x1, x20
    bl _append_cstr
    LOAD_ADDR x1, _str_cfg_app
    bl _append_cstr
    mov x0, sp
    mov w1, #0x1c0
    bl _mkdir

    mov x0, sp
    mov x1, x20
    bl _append_cstr
    LOAD_ADDR x1, _str_cfg_theme
    bl _append_cstr

    cbnz x19, 1f
    mov x0, sp
    LOAD_ADDR x1, _str_light
    mov x2, #5
    bl _atomic_save
    b Lpt_done
1:
    mov x0, sp
    LOAD_ADDR x1, _str_dark
    mov x2, #4
    bl _atomic_save
Lpt_done:
    add sp, sp, #528
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _call_js_1b64(x0 = prefix_cstr, x1 = bytes, x2 = len)
// Calls `<prefix><base64>');` cleanly using heap buffer.
// ----------------------------------------------------------------------------
_call_js_1b64:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    mov x29, sp
    mov x19, x0                     // prefix
    mov x0, x1
    mov x1, x2
    bl _b64_cstr
    mov x20, x0                     // b64
    bl _strlen
    mov x21, x0
    mov x0, x19
    bl _strlen
    add x0, x0, x21
    add x0, x0, #16
    bl _malloc
    cbz x0, 1f
    mov x22, x0
    mov x1, x19
    bl _append_cstr
    mov x1, x20
    bl _append_cstr
    LOAD_ADDR x1, _str_js_q_end
    bl _append_cstr
    mov x0, x22
    bl _eval_js
    mov x0, x22
    bl _free
1:
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// ----------------------------------------------------------------------------
// _call_js_load(x0 = is_boot, x1 = md_bytes, x2 = md_len, x3 = start_write, x4 = has_path)
// Calls window.__boot(...) or window.__loadB64(...)
// ----------------------------------------------------------------------------
_call_js_load:
    stp x29, x30, [sp, #-80]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x23, x24, [sp, #48]
    stp x25, x26, [sp, #64]
    mov x29, sp

    mov x19, x0                     // is_boot
    mov x20, x3                     // start_write
    mov x21, x4                     // has_path

    // Base64 markdown
    mov x0, x1
    mov x1, x2
    bl _b64_cstr
    mov x22, x0                     // b64_md

    // Base64 file label
    LOAD_ADDR x0, _g_file_label
    bl _strlen
    mov x1, x0
    LOAD_ADDR x0, _g_file_label
    bl _b64_cstr
    mov x23, x0                     // b64_label

    mov x0, x22
    bl _strlen
    mov x24, x0
    mov x0, x23
    bl _strlen
    add x0, x0, x24
    add x0, x0, #128
    bl _malloc
    cbz x0, Ljl_done
    mov x25, x0                     // js_buf

    cbnz x19, 1f
    LOAD_ADDR x1, _str_js_load_1
    b 2f
1:
    LOAD_ADDR x1, _str_js_boot_1
2:
    bl _append_cstr
    mov x1, x23
    bl _append_cstr
    LOAD_ADDR x1, _str_js_q_comma_q
    bl _append_cstr
    mov x1, x22
    bl _append_cstr
    LOAD_ADDR x1, _str_js_q_comma
    bl _append_cstr
    cbnz x20, 3f
    LOAD_ADDR x1, _str_0
    b 4f
3:
    LOAD_ADDR x1, _str_1
4:
    bl _append_cstr
    LOAD_ADDR x1, _str_js_comma
    bl _append_cstr
    cbnz x21, 5f
    LOAD_ADDR x1, _str_0
    b 6f
5:
    LOAD_ADDR x1, _str_1
6:
    bl _append_cstr

    cbz x19, 8f
    LOAD_ADDR x1, _str_js_comma_q
    bl _append_cstr
    LOAD_ADDR x8, _g_is_dark
    ldr x9, [x8]
    cbnz x9, 7f
    LOAD_ADDR x1, _str_light
    b 71f
7:
    LOAD_ADDR x1, _str_dark
71:
    bl _append_cstr
    LOAD_ADDR x1, _str_js_q_end
    bl _append_cstr
    b 9f
8:
    LOAD_ADDR x1, _str_js_end
    bl _append_cstr
9:
    mov x0, x25
    bl _eval_js
    mov x0, x25
    bl _free
Ljl_done:
    ldp x25, x26, [sp, #64]
    ldp x23, x24, [sp, #48]
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #80
    ret

// ----------------------------------------------------------------------------
// _set_panel_dir(x0 = panel_obj) -> sets directoryURL to current file's parent or cwd
// ----------------------------------------------------------------------------
_set_panel_dir:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x29, sp
    sub sp, sp, #1040
    mov x19, x0

    LOAD_ADDR x8, _g_has_path
    ldr x9, [x8]
    cbz x9, Lpd_cwd
    LOAD_ADDR x0, _g_target_path
    mov w1, #'/'
    bl _strrchr
    cbz x0, Lpd_cwd
    LOAD_ADDR x1, _g_target_path
    sub x20, x0, x1
    cbz x20, Lpd_cwd
    cmp x20, #1023
    b.hs Lpd_cwd
    mov x0, sp
    mov x2, x20
    bl _memcpy
    strb wzr, [sp, x20]
    b Lpd_apply
Lpd_cwd:
    mov x0, sp
    mov x1, #1024
    bl _getcwd
    cbz x0, Lpd_ret
Lpd_apply:
    mov x0, sp
    bl _nsstr
    mov x2, x0
    LOAD_ADDR x0, _cls_NSURL
    bl _objc_getClass
    LOAD_ADDR x1, _sel_fileURL
    bl _msg1
    mov x2, x0
    mov x0, x19
    LOAD_ADDR x1, _sel_setDirURL
    bl _msg1
Lpd_ret:
    add sp, sp, #1040
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ----------------------------------------------------------------------------
// _do_open_panel() -> native macOS NSOpenPanel + bounded load
// ----------------------------------------------------------------------------
_do_open_panel:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    mov x29, sp
    sub sp, sp, #1056               // [0..1024]=resolved, [1024]=ptr, [1032]=len, [1040]=sw

    LOAD_ADDR x0, _cls_NSOpenPanel
    bl _objc_getClass
    LOAD_ADDR x1, _sel_openPanel
    bl _msg0
    mov x19, x0

    mov x0, x19
    LOAD_ADDR x1, _sel_canFiles
    mov x2, #1
    bl _msg1
    mov x0, x19
    LOAD_ADDR x1, _sel_canDirs
    mov x2, #0
    bl _msg1
    mov x0, x19
    LOAD_ADDR x1, _sel_allowMulti
    mov x2, #0
    bl _msg1
    LOAD_ADDR x0, _str_open_title
    bl _nsstr
    mov x2, x0
    mov x0, x19
    LOAD_ADDR x1, _sel_setPrompt
    bl _msg1
    mov x0, x19
    bl _set_panel_dir

    mov x0, x19
    LOAD_ADDR x1, _sel_runModal
    bl _msg0
    cmp x0, #1                      // NSModalResponseOK
    b.ne Lop_done

    mov x0, x19
    LOAD_ADDR x1, _sel_URL
    bl _msg0
    cbz x0, Lop_done
    LOAD_ADDR x1, _sel_path
    bl _msg0
    cbz x0, Lop_done
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    cbz x0, Lop_done

    mov x1, sp
    bl _resolve_path
    cbnz x0, Lop_err

    mov x0, sp
    add x1, sp, #1024
    add x2, sp, #1032
    add x3, sp, #1040
    bl _read_file_bounded
    cbnz x0, Lop_err

    // Lock onto new path
    LOAD_ADDR x0, _g_target_path
    mov x1, sp
    mov x2, #1024
    bl _memcpy
    LOAD_ADDR x8, _g_has_path
    mov x9, #1
    str x9, [x8]
    LOAD_ADDR x8, _g_dirty
    str xzr, [x8]
    LOAD_ADDR x0, _g_target_path
    bl _set_label_from_path
    bl _update_watch_stamp
    bl _set_win_title

    mov x0, #0                      // __loadB64
    ldr x1, [sp, #1024]
    ldr x2, [sp, #1032]
    ldr x3, [sp, #1040]
    mov x4, #1
    bl _call_js_load
    ldr x0, [sp, #1024]
    bl _free
    b Lop_done

Lop_err:
    LOAD_ADDR x0, _str_err_open
    bl _strlen
    mov x2, x0
    LOAD_ADDR x0, _str_js_toast_1
    LOAD_ADDR x1, _str_err_open
    bl _call_js_1b64

Lop_done:
    add sp, sp, #1056
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// ----------------------------------------------------------------------------
// _do_save_panel(x0 = data, x1 = len, x2 = post_op, x3 = is_html_export)
// post_op: 0=none, 'Q'=quit, 'W'=new, 'P'=open, 'L'=reload
// ----------------------------------------------------------------------------
_do_save_panel:
    stp x29, x30, [sp, #-64]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x23, x24, [sp, #48]
    mov x29, sp
    sub sp, sp, #1312               // [0..1024]=resolved, [1024..1312]=def_name

    mov x19, x0                     // data
    mov x20, x1                     // len
    mov x21, x2                     // post_op
    mov x22, x3                     // is_html

    LOAD_ADDR x0, _cls_NSSavePanel
    bl _objc_getClass
    LOAD_ADDR x1, _sel_savePanel
    bl _msg0
    mov x23, x0

    // Prompt & default filename
    cbnz x22, Lsp_html_meta
    LOAD_ADDR x0, _str_save_title
    bl _nsstr
    mov x2, x0
    mov x0, x23
    LOAD_ADDR x1, _sel_setPrompt
    bl _msg1
    LOAD_ADDR x0, _g_file_label
    bl _nsstr
    b Lsp_set_name

Lsp_html_meta:
    LOAD_ADDR x0, _str_export_title
    bl _nsstr
    mov x2, x0
    mov x0, x23
    LOAD_ADDR x1, _sel_setPrompt
    bl _msg1
    // Build <stem>.html (preserve leading dot on dotfiles)
    add x0, sp, #1024
    LOAD_ADDR x1, _g_file_label
    bl _append_cstr
    add x0, sp, #1024
    mov w1, #'.'
    bl _strrchr
    add x8, sp, #1024
    cbz x0, 1f
    cmp x0, x8
    b.eq 1f
    strb wzr, [x0]
    b 2f
1:
    add x0, sp, #1024
    bl _strlen
    add x8, sp, #1024
    add x0, x8, x0
2:
    LOAD_ADDR x1, _str_html_ext
    bl _append_cstr
    add x0, sp, #1024
    bl _nsstr

Lsp_set_name:
    mov x2, x0
    mov x0, x23
    LOAD_ADDR x1, _sel_setNameField
    bl _msg1
    mov x0, x23
    bl _set_panel_dir

    mov x0, x23
    LOAD_ADDR x1, _sel_runModal
    bl _msg0
    cmp x0, #1
    b.ne Lsp_done

    mov x0, x23
    LOAD_ADDR x1, _sel_URL
    bl _msg0
    cbz x0, Lsp_done
    LOAD_ADDR x1, _sel_path
    bl _msg0
    cbz x0, Lsp_done
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    cbz x0, Lsp_done

    mov x1, sp
    bl _resolve_path
    cbnz x0, Lsp_err

    mov x0, sp
    mov x1, x19
    mov x2, x20
    bl _atomic_save
    cbnz x0, Lsp_err

    // If HTML export, show toast and return (do not change locked .md path)
    cbz x22, Lsp_md_saved
    LOAD_ADDR x0, _str_toast_export
    bl _eval_js
    b Lsp_done

Lsp_md_saved:
    LOAD_ADDR x0, _g_target_path
    mov x1, sp
    mov x2, #1024
    bl _memcpy
    LOAD_ADDR x8, _g_has_path
    mov x9, #1
    str x9, [x8]
    LOAD_ADDR x8, _g_dirty
    str xzr, [x8]
    LOAD_ADDR x0, _g_target_path
    bl _set_label_from_path
    bl _update_watch_stamp
    bl _set_win_title

    mov x0, x21
    bl _after_save_action
    b Lsp_done

Lsp_err:
    cbnz x22, Lsp_exp_err
    LOAD_ADDR x0, _str_err_save
    bl _strlen
    mov x2, x0
    LOAD_ADDR x0, _str_js_save_err
    LOAD_ADDR x1, _str_err_save
    bl _call_js_1b64
    b Lsp_done
Lsp_exp_err:
    LOAD_ADDR x0, _str_toast_exp_err
    bl _eval_js

Lsp_done:
    add sp, sp, #1312
    ldp x23, x24, [sp, #48]
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #64
    ret

// ----------------------------------------------------------------------------
// _do_new_doc() -> reset to Untitled.md in Write mode
// ----------------------------------------------------------------------------
_do_new_doc:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    LOAD_ADDR x8, _g_has_path
    str xzr, [x8]
    LOAD_ADDR x8, _g_dirty
    str xzr, [x8]
    LOAD_ADDR x0, _g_file_label
    LOAD_ADDR x1, _str_untitled
    bl _append_cstr
    bl _set_win_title
    mov x0, #0
    LOAD_ADDR x1, _str_untitled
    mov x2, #0
    mov x3, #1
    mov x4, #0
    bl _call_js_load
    ldp x29, x30, [sp], #16
    ret

// ----------------------------------------------------------------------------
// _do_reload_doc() -> re-read locked path from disk
// ----------------------------------------------------------------------------
_do_reload_doc:
    stp x29, x30, [sp, #-48]!
    mov x29, sp
    LOAD_ADDR x8, _g_has_path
    ldr x9, [x8]
    cbz x9, 1f
    LOAD_ADDR x0, _g_target_path
    add x1, sp, #16                 // ptr
    add x2, sp, #24                 // len
    add x3, sp, #32                 // sw
    bl _read_file_bounded
    cbnz x0, 1f
    LOAD_ADDR x8, _g_dirty
    str xzr, [x8]
    bl _update_watch_stamp
    bl _set_win_title
    mov x0, #0
    ldr x1, [sp, #16]
    ldr x2, [sp, #24]
    ldr x3, [sp, #32]
    mov x4, #1
    bl _call_js_load
    ldr x0, [sp, #16]
    bl _free
    LOAD_ADDR x0, _str_toast_reload
    bl _eval_js
1:
    ldp x29, x30, [sp], #48
    ret

// ----------------------------------------------------------------------------
// _after_save_action(x0 = post_op: 0|'Q'|'W'|'P'|'L')
// ----------------------------------------------------------------------------
_after_save_action:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp
    mov x19, x0

    cmp w19, #'Q'
    b.eq Lasa_quit
    cmp w19, #'W'
    b.eq Lasa_new
    cmp w19, #'P'
    b.eq Lasa_open
    cmp w19, #'L'
    b.eq Lasa_reload

    // Default: notify UI of successful save + current file label
    LOAD_ADDR x0, _g_file_label
    bl _strlen
    mov x2, x0
    LOAD_ADDR x0, _str_js_save_ok
    LOAD_ADDR x1, _g_file_label
    bl _call_js_1b64
    b Lasa_done

Lasa_quit:
    LOAD_ADDR x8, _g_app
    ldr x0, [x8]
    LOAD_ADDR x1, _sel_terminate
    mov x2, #0
    bl _msg1
    b Lasa_done
Lasa_new:
    bl _do_new_doc
    b Lasa_done
Lasa_open:
    LOAD_ADDR x0, _g_file_label
    bl _strlen
    mov x2, x0
    LOAD_ADDR x0, _str_js_save_ok
    LOAD_ADDR x1, _g_file_label
    bl _call_js_1b64
    bl _do_open_panel
    b Lasa_done
Lasa_reload:
    bl _do_reload_doc
Lasa_done:
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ============================================================================
// Objective-C Delegate Callbacks (registered dynamically on FerriteDelegate)
// ============================================================================

// _on_popup_deny(self, _cmd, wv, cfg, action, features) -> NULL (blocks popups)
_on_popup_deny:
    mov x0, #0
    ret

// _on_app_term_last(self, _cmd, app) -> YES (1)
_on_app_term_last:
    mov x0, #1
    ret

// _on_open_file(self, _cmd, app, filename_nsstr) -> BOOL
// Handles macOS Finder double-click, "Open With", and Dock drag-and-drop!
_on_open_file:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    str x21, [sp, #32]
    mov x29, sp
    sub sp, sp, #1056               // [0..1024]=resolved, [1024]=ptr, [1032]=len, [1040]=sw

    mov x0, x3                      // NSString *filename
    cbz x0, Lof_no
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    cbz x0, Lof_no

    mov x1, sp
    bl _resolve_path
    cbnz x0, Lof_no

    // If already booted and dirty, ask before clobbering unsaved edits
    LOAD_ADDR x8, _g_booted
    ldr x19, [x8]
    cbz x19, Lof_read
    LOAD_ADDR x8, _g_dirty
    ldr x9, [x8]
    cbnz x9, Lof_no

Lof_read:
    mov x0, sp
    add x1, sp, #1024
    add x2, sp, #1032
    add x3, sp, #1040
    bl _read_file_bounded
    cbnz x0, Lof_no

    LOAD_ADDR x0, _g_target_path
    mov x1, sp
    mov x2, #1024
    bl _memcpy
    LOAD_ADDR x8, _g_has_path
    mov x9, #1
    str x9, [x8]
    LOAD_ADDR x8, _g_dirty
    str xzr, [x8]
    LOAD_ADDR x0, _g_target_path
    bl _set_label_from_path
    bl _update_watch_stamp
    bl _set_win_title

    cbnz x19, Lof_live_load

    // Cold launch before WebView handshake: replace _g_init_md buffer
    LOAD_ADDR x8, _g_init_md
    ldr x0, [x8]
    cbz x0, 1f
    bl _free
1:
    ldr x1, [sp, #1024]
    ldr x2, [sp, #1032]
    ldr x3, [sp, #1040]
    LOAD_ADDR x8, _g_init_md
    str x1, [x8]
    LOAD_ADDR x8, _g_init_md_len
    str x2, [x8]
    LOAD_ADDR x8, _g_start_write
    str x3, [x8]
    mov x0, #1
    b Lof_ret

Lof_live_load:
    mov x0, #0                      // window.__loadB64
    ldr x1, [sp, #1024]
    ldr x2, [sp, #1032]
    ldr x3, [sp, #1040]
    mov x4, #1
    bl _call_js_load
    ldr x0, [sp, #1024]
    bl _free
    LOAD_ADDR x8, _g_win
    ldr x0, [x8]
    cbz x0, 2f
    LOAD_ADDR x1, _sel_makeKey
    mov x2, #0
    bl _msg1
2:
    mov x0, #1
    b Lof_ret

Lof_no:
    mov x0, #0
Lof_ret:
    add sp, sp, #1056
    ldr x21, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// _on_window_should_close(self, _cmd, sender) -> BOOL
_on_window_should_close:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    LOAD_ADDR x8, _g_dirty
    ldr x9, [x8]
    cbz x9, 1f
    LOAD_ADDR x0, _str_js_req_quit
    bl _eval_js
    mov x0, #0                      // NO — show Save/Discard/Cancel sheet
    b 2f
1:
    mov x0, #1                      // YES — clean close
2:
    ldp x29, x30, [sp], #16
    ret

// _on_nav_policy(self, _cmd, wv, action, handler_block)
// Air-gapped WKWebView lock: allows ONLY "about:blank" and "about:blank#..."
_on_nav_policy:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    str x21, [sp, #32]
    mov x29, sp

    mov x19, x4                     // decisionHandler ObjC block
    mov x21, #0                     // default: WKNavigationActionPolicyCancel (0)

    mov x0, x3                      // action
    LOAD_ADDR x1, _sel_request
    bl _msg0
    cbz x0, Lnp_call
    LOAD_ADDR x1, _sel_URL
    bl _msg0
    cbz x0, Lnp_call
    LOAD_ADDR x1, _sel_absStr
    bl _msg0
    cbz x0, Lnp_call
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    cbz x0, Lnp_call
    mov x20, x0

    // Exact "about:blank"
    LOAD_ADDR x1, _str_about_blank
    bl _strcmp
    cbz w0, Lnp_allow

    // Prefix "about:blank#"
    mov x0, x20
    LOAD_ADDR x1, _str_about_hash
    mov x2, #12
    bl _strncmp
    cbnz w0, Lnp_call

Lnp_allow:
    mov x21, #1                     // WKNavigationActionPolicyAllow (1)

Lnp_call:
    // Invoke Objective-C block: ((void(*)(id, long))block->invoke)(block, policy)
    ldr x8, [x19, #16]
    mov x0, x19
    mov x1, x21
    blr x8

    ldr x21, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// _on_watch_tick(self, _cmd, timer) — 250ms live disk hot-reload watcher
_on_watch_tick:
    stp x29, x30, [sp, #-48]!
    mov x29, sp
    sub sp, sp, #192                // [0..144]=stat, [144]=ptr, [152]=len, [160]=sw

    LOAD_ADDR x8, _g_has_path
    ldr x9, [x8]
    cbz x9, Lwt_done

    LOAD_ADDR x0, _g_target_path
    mov x1, sp
    bl _stat
    cbnz w0, Lwt_done

    ldr x1, [sp, #OFF_ST_MTIME_SEC]
    ldr x2, [sp, #OFF_ST_MTIME_NSEC]
    ldr x3, [sp, #OFF_ST_SIZE]
    LOAD_ADDR x8, _g_watch_sec
    ldr x4, [x8]
    LOAD_ADDR x9, _g_watch_nsec
    ldr x5, [x9]
    LOAD_ADDR x10, _g_watch_size
    ldr x6, [x10]

    cmp x1, x4
    b.ne Lwt_changed
    cmp x2, x5
    b.ne Lwt_changed
    cmp x3, x6
    b.eq Lwt_done

Lwt_changed:
    str x1, [x8]
    str x2, [x9]
    str x3, [x10]

    LOAD_ADDR x8, _g_dirty
    ldr x9, [x8]
    cbnz x9, Lwt_conflict

    LOAD_ADDR x0, _g_target_path
    add x1, sp, #144
    add x2, sp, #152
    add x3, sp, #160
    bl _read_file_bounded
    cbnz x0, Lwt_done

    LOAD_ADDR x0, _str_js_hot_1
    ldr x1, [sp, #144]
    ldr x2, [sp, #152]
    bl _call_js_1b64
    ldr x0, [sp, #144]
    bl _free
    b Lwt_done

Lwt_conflict:
    LOAD_ADDR x0, _str_js_conflict
    bl _eval_js

Lwt_done:
    add sp, sp, #192
    ldp x29, x30, [sp], #48
    ret

// _on_ipc_message(self, _cmd, ucc, message)
// Pathless 1-byte opcode dispatch: I, S/Q/W/P/L, A, H, O, N, R, D, T, C, V, X
_on_ipc_message:
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    mov x29, sp

    mov x0, x3                      // WKScriptMessage*
    LOAD_ADDR x1, _sel_body
    bl _msg0
    cbz x0, Lipc_done
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    cbz x0, Lipc_done
    mov x19, x0                     // cstr
    bl _strlen
    cbz x0, Lipc_done
    mov x20, x0                     // total len
    ldrb w21, [x19]                 // opcode byte
    add x22, x19, #1                // payload ptr
    sub x20, x20, #1                // payload len

    cmp w21, #'I'
    b.eq Lipc_init
    cmp w21, #'S'
    b.eq Lipc_save
    cmp w21, #'Q'
    b.eq Lipc_save
    cmp w21, #'W'
    b.eq Lipc_save
    cmp w21, #'P'
    b.eq Lipc_save
    cmp w21, #'L'
    b.eq Lipc_save
    cmp w21, #'A'
    b.eq Lipc_save_as
    cmp w21, #'H'
    b.eq Lipc_export_html
    cmp w21, #'O'
    b.eq Lipc_open
    cmp w21, #'N'
    b.eq Lipc_new
    cmp w21, #'R'
    b.eq Lipc_reload
    cmp w21, #'D'
    b.eq Lipc_dirty
    cmp w21, #'T'
    b.eq Lipc_theme
    cmp w21, #'C'
    b.eq Lipc_copy
    cmp w21, #'V'
    b.eq Lipc_paste
    cmp w21, #'X'
    b.eq Lipc_quit
    b Lipc_done

Lipc_init:
    // One-shot guard: prevents duplicate 'I' IPC from dereferencing freed _g_init_md
    LOAD_ADDR x8, _g_booted
    ldr x9, [x8]
    cbnz x9, Lipc_done
    mov x9, #1
    str x9, [x8]

    mov x0, #1                      // is_boot = 1
    LOAD_ADDR x8, _g_init_md
    ldr x1, [x8]
    LOAD_ADDR x9, _g_init_md_len
    ldr x2, [x9]
    LOAD_ADDR x10, _g_start_write
    ldr x3, [x10]
    LOAD_ADDR x11, _g_has_path
    ldr x4, [x11]
    bl _call_js_load
    LOAD_ADDR x8, _g_init_md
    ldr x0, [x8]
    str xzr, [x8]
    LOAD_ADDR x9, _g_init_md_len
    str xzr, [x9]
    cbz x0, Lipc_done
    bl _free
    b Lipc_done

Lipc_save:
    // Determine post_op (0 for 'S', else w21)
    mov w0, #0
    cmp w21, #'S'
    csel w21, w0, w21, eq
    LOAD_ADDR x8, _g_has_path
    ldr x9, [x8]
    cbz x9, Lipc_save_untitled
    LOAD_ADDR x0, _g_target_path
    mov x1, x22
    mov x2, x20
    bl _atomic_save
    cbnz x0, Lipc_save_err
    LOAD_ADDR x8, _g_dirty
    str xzr, [x8]
    bl _update_watch_stamp
    bl _set_win_title
    mov x0, x21
    bl _after_save_action
    b Lipc_done

Lipc_save_untitled:
    mov x0, x22
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _do_save_panel
    b Lipc_done

Lipc_save_err:
    LOAD_ADDR x0, _str_err_save
    bl _strlen
    mov x2, x0
    LOAD_ADDR x0, _str_js_save_err
    LOAD_ADDR x1, _str_err_save
    bl _call_js_1b64
    b Lipc_done

Lipc_save_as:
    mov x0, x22
    mov x1, x20
    mov x2, #0
    mov x3, #0
    bl _do_save_panel
    b Lipc_done

Lipc_export_html:
    mov x0, x22
    mov x1, x20
    mov x2, #0
    mov x3, #1
    bl _do_save_panel
    b Lipc_done

Lipc_open:
    bl _do_open_panel
    b Lipc_done

Lipc_new:
    bl _do_new_doc
    b Lipc_done

Lipc_reload:
    bl _do_reload_doc
    b Lipc_done

Lipc_dirty:
    cbz x20, Lipc_done
    ldrb w8, [x22]
    cmp w8, #'1'
    cset x9, eq
    LOAD_ADDR x10, _g_dirty
    str x9, [x10]
    bl _set_win_title
    b Lipc_done

Lipc_theme:
    cbz x20, Lipc_done
    ldrb w8, [x22]
    cmp w8, #'d'
    cset x9, eq
    LOAD_ADDR x10, _g_is_dark
    str x9, [x10]
    mov x0, x9
    bl _apply_win_appearance
    LOAD_ADDR x10, _g_is_dark
    ldr x0, [x10]
    bl _persist_theme
    b Lipc_done

Lipc_copy:
    movz x8, #0x0000
    movk x8, #0x0040, lsl #16       // 4 MiB cap
    cmp x20, x8
    b.hi Lipc_done
    LOAD_ADDR x0, _cls_NSPasteboard
    bl _objc_getClass
    LOAD_ADDR x1, _sel_genPB
    bl _msg0
    mov x21, x0                     // pb
    LOAD_ADDR x1, _sel_clearPB
    bl _msg0
    mov x0, x22
    bl _nsstr
    mov x19, x0                     // nsText
    LOAD_ADDR x0, _str_pb_utf8
    bl _nsstr
    mov x3, x0                      // nsType
    mov x0, x21
    LOAD_ADDR x1, _sel_setStrType
    mov x2, x19
    bl _msg2
    b Lipc_done

Lipc_paste:
    LOAD_ADDR x0, _cls_NSPasteboard
    bl _objc_getClass
    LOAD_ADDR x1, _sel_genPB
    bl _msg0
    mov x21, x0
    LOAD_ADDR x0, _str_pb_utf8
    bl _nsstr
    mov x2, x0
    mov x0, x21
    LOAD_ADDR x1, _sel_strForType
    bl _msg1
    cbz x0, Lipc_done
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    cbz x0, Lipc_done
    mov x19, x0
    bl _strlen
    movz x8, #0x0000
    movk x8, #0x0040, lsl #16       // 4 MiB cap
    cmp x0, x8
    b.hi Lipc_done
    mov x2, x0
    LOAD_ADDR x0, _str_js_paste_1
    mov x1, x19
    bl _call_js_1b64
    b Lipc_done

Lipc_quit:
    LOAD_ADDR x8, _g_app
    ldr x0, [x8]
    LOAD_ADDR x1, _sel_terminate
    mov x2, #0
    bl _msg1

Lipc_done:
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// ============================================================================
// _register_delegate_class() -> x0 = allocated FerriteDelegate instance
// Dynamically creates Objective-C class FerriteDelegate : NSObject in pure ASM
// ============================================================================
_register_delegate_class:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x29, sp

    LOAD_ADDR x0, _cls_NSObject
    bl _objc_getClass
    LOAD_ADDR x1, _cls_FerriteDel
    mov x2, #0
    bl _objc_allocateClassPair
    mov x19, x0

    // 1. userContentController:didReceiveScriptMessage:
    LOAD_ADDR x0, _sel_didRecvMsg
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    LOAD_ADDR x2, _on_ipc_message
    LOAD_ADDR x3, _typ_ipc
    bl _class_addMethod

    // 2. webView:decidePolicyForNavigationAction:decisionHandler:
    LOAD_ADDR x0, _sel_navPolicy
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    LOAD_ADDR x2, _on_nav_policy
    LOAD_ADDR x3, _typ_nav
    bl _class_addMethod

    // 3. webView:createWebViewWithConfiguration:forNavigationAction:windowFeatures:
    LOAD_ADDR x0, _sel_createWV
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    LOAD_ADDR x2, _on_popup_deny
    LOAD_ADDR x3, _typ_popup
    bl _class_addMethod

    // 4. windowShouldClose:
    LOAD_ADDR x0, _sel_winShouldCls
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    LOAD_ADDR x2, _on_window_should_close
    LOAD_ADDR x3, _typ_bool1
    bl _class_addMethod

    // 5. applicationShouldTerminateAfterLastWindowClosed:
    LOAD_ADDR x0, _sel_appTermLast
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    LOAD_ADDR x2, _on_app_term_last
    LOAD_ADDR x3, _typ_bool1
    bl _class_addMethod

    // 6. application:openFile:
    LOAD_ADDR x0, _sel_appOpenFile
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    LOAD_ADDR x2, _on_open_file
    LOAD_ADDR x3, _typ_bool2
    bl _class_addMethod

    // 7. onWatchTick:
    LOAD_ADDR x0, _sel_onWatchTick
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    LOAD_ADDR x2, _on_watch_tick
    LOAD_ADDR x3, _typ_void1
    bl _class_addMethod

    mov x0, x19
    bl _objc_registerClassPair

    mov x0, x19
    LOAD_ADDR x1, _sel_alloc
    bl _msg0
    LOAD_ADDR x1, _sel_init
    bl _msg0

    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// ============================================================================
// _main(w0 = argc, x1 = argv)
// ============================================================================
.globl _main
_main:
    stp x29, x30, [sp, #-80]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x23, x24, [sp, #48]
    stp x25, x26, [sp, #64]
    mov x29, sp
    sub sp, sp, #32

    mov w19, w0                     // argc
    mov x20, x1                     // argv

    // CLI argument check
    cmp w19, #2
    b.gt Lmain_usage_err
    b.lt Lmain_untitled

    ldr x21, [x20, #8]              // argv[1]

    // --version / -V
    mov x0, x21
    LOAD_ADDR x1, _str_flag_v
    bl _strcmp
    cbz w0, Lmain_version
    mov x0, x21
    LOAD_ADDR x1, _str_flag_version
    bl _strcmp
    cbz w0, Lmain_version

    // --help / -h
    mov x0, x21
    LOAD_ADDR x1, _str_flag_h
    bl _strcmp
    cbz w0, Lmain_help
    mov x0, x21
    LOAD_ADDR x1, _str_flag_help
    bl _strcmp
    cbz w0, Lmain_help

    // Ignore macOS LaunchServices -psn_* argument when launched from Finder/Applications
    mov x0, x21
    LOAD_ADDR x1, _str_psn_prefix
    mov x2, #5
    bl _strncmp
    cbz w0, Lmain_untitled

    // Resolve and read target file
    mov x0, x21
    LOAD_ADDR x1, _g_target_path
    bl _resolve_path
    cbnz x0, Lmain_path_err

    // Need autorelease pool for NSString UTF-8 validation
    bl _objc_autoreleasePoolPush
    mov x25, x0

    LOAD_ADDR x0, _g_target_path
    LOAD_ADDR x1, _g_init_md
    LOAD_ADDR x2, _g_init_md_len
    LOAD_ADDR x3, _g_start_write
    bl _read_file_bounded
    cbnz x0, Lmain_read_err

    LOAD_ADDR x8, _g_has_path
    mov x9, #1
    str x9, [x8]
    LOAD_ADDR x0, _g_target_path
    bl _set_label_from_path
    bl _update_watch_stamp
    b Lmain_gui

Lmain_untitled:
    bl _objc_autoreleasePoolPush
    mov x25, x0
    LOAD_ADDR x0, _g_file_label
    LOAD_ADDR x1, _str_untitled
    bl _append_cstr
    mov x0, #1
    bl _malloc
    strb wzr, [x0]
    LOAD_ADDR x8, _g_init_md
    str x0, [x8]
    LOAD_ADDR x8, _g_start_write
    mov x9, #1
    str x9, [x8]

Lmain_gui:
    // 1. Initialize NSApplication
    LOAD_ADDR x0, _cls_NSApp
    bl _objc_getClass
    LOAD_ADDR x1, _sel_sharedApp
    bl _msg0
    mov x21, x0                     // app
    LOAD_ADDR x8, _g_app
    str x21, [x8]

    mov x0, x21
    LOAD_ADDR x1, _sel_setActPol
    mov x2, #0                      // NSApplicationActivationPolicyRegular
    bl _msg1

    // 2. Register FerriteDelegate & attach to NSApplication
    bl _register_delegate_class
    mov x22, x0                     // delegate
    LOAD_ADDR x8, _g_delegate
    str x22, [x8]

    mov x0, x21
    LOAD_ADDR x1, _sel_setDelegate
    mov x2, x22
    bl _msg1

    // 3. Determine initial theme (saved preference or macOS system appearance)
    bl _load_saved_theme
    cmp x0, #0
    b.ge Lmain_store_theme
    // Inspect [app effectiveAppearance].name for "Dark"
    mov x0, x21
    LOAD_ADDR x1, _sel_effApp
    bl _msg0
    cbz x0, Lmain_light_def
    LOAD_ADDR x1, _sel_name
    bl _msg0
    cbz x0, Lmain_light_def
    LOAD_ADDR x1, _sel_UTF8String
    bl _msg0
    cbz x0, Lmain_light_def
    LOAD_ADDR x1, _str_dark_word
    bl _strstr
    cmp x0, #0
    cset x0, ne
    b Lmain_store_theme
Lmain_light_def:
    mov x0, #0
Lmain_store_theme:
    LOAD_ADDR x8, _g_is_dark
    str x0, [x8]

    // 4. Create NSWindow (980x760)
    LOAD_ADDR x0, _cls_NSWindow
    bl _objc_getClass
    LOAD_ADDR x1, _sel_alloc
    bl _msg0
    mov x23, x0
    LOAD_ADDR x0, _sel_initWin
    bl _sel_registerName
    mov x1, x0
    mov x0, x23
    LOAD_ADDR x8, _f_120
    ldr d0, [x8]
    ldr d1, [x8]
    LOAD_ADDR x8, _f_980
    ldr d2, [x8]
    LOAD_ADDR x8, _f_760
    ldr d3, [x8]
    mov x2, #NS_WIN_STYLE
    mov x3, #NS_BACKING_BUF
    mov x4, #0
    bl _objc_msgSend
    mov x23, x0                     // win
    LOAD_ADDR x8, _g_win
    str x23, [x8]

    mov x0, x23
    LOAD_ADDR x1, _sel_center
    bl _msg0
    mov x0, x23
    LOAD_ADDR x1, _sel_setDelegate
    mov x2, x22
    bl _msg1
    bl _set_win_title
    LOAD_ADDR x8, _g_is_dark
    ldr x0, [x8]
    bl _apply_win_appearance

    // 5. Create Air-Gapped Ephemeral WKWebViewConfiguration
    LOAD_ADDR x0, _cls_WKConfig
    bl _objc_getClass
    LOAD_ADDR x1, _sel_alloc
    bl _msg0
    LOAD_ADDR x1, _sel_init
    bl _msg0
    mov x24, x0                     // cfg

    // Non-persistent data store (zero cookies/cache/disk persistence!)
    LOAD_ADDR x0, _cls_WKDataStore
    bl _objc_getClass
    LOAD_ADDR x1, _sel_nonPersist
    bl _msg0
    mov x2, x0
    mov x0, x24
    LOAD_ADDR x1, _sel_setDataStore
    bl _msg1

    // Register IPC handler "ferrite"
    mov x0, x24
    LOAD_ADDR x1, _sel_ucc
    bl _msg0
    mov x26, x0
    LOAD_ADDR x0, _str_ipc_name
    bl _nsstr
    mov x3, x0
    mov x0, x26
    LOAD_ADDR x1, _sel_addMsgHdlr
    mov x2, x22
    bl _msg2

    // 6. Create WKWebView
    LOAD_ADDR x0, _cls_WKWebView
    bl _objc_getClass
    LOAD_ADDR x1, _sel_alloc
    bl _msg0
    mov x26, x0
    LOAD_ADDR x0, _sel_initWV
    bl _sel_registerName
    mov x1, x0
    mov x0, x26
    LOAD_ADDR x8, _f_zero
    ldr d0, [x8]
    ldr d1, [x8]
    LOAD_ADDR x8, _f_980
    ldr d2, [x8]
    LOAD_ADDR x8, _f_760
    ldr d3, [x8]
    mov x2, x24
    bl _objc_msgSend
    mov x26, x0                     // wv
    LOAD_ADDR x8, _g_wv
    str x26, [x8]

    mov x0, x26
    LOAD_ADDR x1, _sel_setAutoresize
    mov x2, #NS_AUTORESIZE_WH
    bl _msg1
    mov x0, x26
    LOAD_ADDR x1, _sel_setBackFwd
    mov x2, #0
    bl _msg1
    mov x0, x26
    LOAD_ADDR x1, _sel_setNavDel
    mov x2, x22
    bl _msg1
    mov x0, x26
    LOAD_ADDR x1, _sel_setUIDel
    mov x2, x22
    bl _msg1

    // Attach WKWebView to window contentView
    mov x0, x23
    LOAD_ADDR x1, _sel_contentView
    bl _msg0
    LOAD_ADDR x1, _sel_addSubview
    mov x2, x26
    bl _msg1

    // 7. Decompress embedded zlib UI payload & load into WKWebView
    LOAD_ADDR x8, _ui_raw_len
    ldr x24, [x8]
    add x0, x24, #1
    bl _malloc
    mov x20, x0                     // html_buf
    str x24, [sp]                   // destLen
    mov x0, x20
    mov x1, sp
    LOAD_ADDR x2, _ui_z_data
    LOAD_ADDR x8, _ui_z_len
    ldr x3, [x8]
    bl _uncompress
    strb wzr, [x20, x24]

    mov x0, x20
    bl _nsstr
    mov x2, x0
    mov x0, x26
    LOAD_ADDR x1, _sel_loadHTML
    mov x3, #0                      // baseURL: nil
    bl _msg2
    mov x0, x20
    bl _free

    // 8. Start 0.25s NSTimer for live disk hot-reload watching
    LOAD_ADDR x0, _cls_NSTimer
    bl _objc_getClass
    mov x20, x0
    LOAD_ADDR x0, _sel_onWatchTick
    bl _sel_registerName
    mov x24, x0                     // tick SEL
    LOAD_ADDR x0, _sel_schedTimer
    bl _sel_registerName
    mov x1, x0
    mov x0, x20
    LOAD_ADDR x8, _f_watch_iv
    ldr d0, [x8]
    mov x2, x22                     // target: delegate
    mov x3, x24                     // selector: onWatchTick:
    mov x4, #0                      // userInfo: nil
    mov x5, #1                      // repeats: YES
    bl _objc_msgSend

    // 9. Show window & run native macOS Cocoa event loop
    mov x0, x23
    LOAD_ADDR x1, _sel_makeKey
    mov x2, #0
    bl _msg1
    mov x0, x21
    LOAD_ADDR x1, _sel_actIgnore
    mov x2, #1
    bl _msg1
    mov x0, x21
    LOAD_ADDR x1, _sel_run
    bl _msg0

    mov x0, x25
    bl _objc_autoreleasePoolPop
    mov w0, #0
    b Lmain_exit

Lmain_version:
    LOAD_ADDR x0, _str_version
    bl _strlen
    mov x2, x0
    mov w0, #1
    LOAD_ADDR x1, _str_version
    bl _write
    mov w0, #0
    b Lmain_exit

Lmain_help:
    LOAD_ADDR x0, _str_help
    bl _strlen
    mov x2, x0
    mov w0, #1
    LOAD_ADDR x1, _str_help
    bl _write
    mov w0, #0
    b Lmain_exit

Lmain_usage_err:
    LOAD_ADDR x0, _str_usage_err
    bl _strlen
    mov x2, x0
    mov w0, #2
    LOAD_ADDR x1, _str_usage_err
    bl _write
    mov w0, #1
    b Lmain_exit

Lmain_path_err:
    LOAD_ADDR x0, _str_err_path
    bl _strlen
    mov x2, x0
    mov w0, #2
    LOAD_ADDR x1, _str_err_path
    bl _write
    mov w0, #1
    b Lmain_exit

Lmain_read_err:
    mov x0, x25
    bl _objc_autoreleasePoolPop
    LOAD_ADDR x0, _str_err_read
    bl _strlen
    mov x2, x0
    mov w0, #2
    LOAD_ADDR x1, _str_err_read
    bl _write
    mov w0, #1

Lmain_exit:
    add sp, sp, #32
    ldp x25, x26, [sp, #64]
    ldp x23, x24, [sp, #48]
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #80
    ret

.subsections_via_symbols
