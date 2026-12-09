# Preset: rust-desktop

Extra questions for desktop applications written in Rust (Tauri, Electron with a Rust core, egui, Slint, or native code). Apply these on top of the main phases. Assume an attacker who has the application installed on their own machine.

## Desktop attack surface
- IPC: list every command the frontend can call. Which ones touch the filesystem, the shell, the network or credentials? Is there authorization per window or origin, or can any loaded content call every command?
- WebView: navigation restrictions, CSP, `remote` or external URL loading, and whether a malicious page or compromised frontend dependency can reach IPC.
- Custom protocol handlers, deep links and URL parsing: path traversal, argument injection, opening arbitrary files.
- Localhost servers: are they bound to 127.0.0.1, authenticated, and protected against DNS rebinding and CSRF?
- Process spawning: shell use, argument construction, which environment is inherited, and whether child processes outlive the app.
- File and directory permissions, temporary files, and where caches and logs live.
- Credential storage: OS keychain vs files; whether secrets reach logs, crash reports or the frontend.
- Auto-update: signature verification, downgrade protection, what happens if the update server is compromised, and whether the installer runs with elevated privileges.
- Debug or development interfaces (devtools, dev-only IPC commands, verbose logging) left on in release builds.
- Clipboard, notifications and screen capture, where relevant.

## Rust-specific
- Every `unsafe` block and every FFI boundary: what invariant does it rely on, and who upholds it?
- Panics across FFI or in threads, `unwrap()`/`expect()` on input from outside the program, and lock poisoning.
- Async: cancellation safety, blocking calls inside the runtime, holding a `Mutex` or `RwLock` across `.await`.
- Unbounded allocations from untrusted sizes, integer casts with `as`, and overflow in release builds.
- Error handling that hides failures (`let _ =`, `.ok()`, swallowed `Result`s on security-relevant paths).
- Cargo features that turn on capabilities the app doesn't need (for example Tauri allowlist or capability files that are too broad).

## Attackers to model
A malicious website shown inside the app · a compromised npm or crate dependency · an unprivileged local user · malware running as the same user (state what you cannot defend against) · a malicious project or file the user imports · a compromised update server · someone with physical access · a compromised outside service the app trusts.

## Supply chain
Review `Cargo.toml`, `Cargo.lock`, workspace settings, `build.rs` scripts, proc macros, native libraries, `cargo audit` / `cargo deny` results, reproducible builds, and code-signing and notarization in the release pipeline.
