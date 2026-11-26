# Technical Notes

## Browser Isolation and Conditional Exports

The root (`.`) and `./memory` exports contain zero `node:*` imports so browser bundles and import maps never pull in Node.js filesystem modules. The file-backed adapter is exposed exclusively under the `./file` Node-only conditional export:

- `.` -> `browser`: `./build/browser/src/index.js`, `node`: `./build/node/src/index.js`
- `./memory` -> `browser`: `./build/browser/src/memory.js`, `node`: `./build/node/src/memory.js`
- `./file` -> `node`: `./build/node/src/file.js`

## Environment Fallback and Defensive Cloning

When `globalThis.localStorage` is absent or incomplete, `createWebStorage()` delegates cleanly to `createMemoryStorage()` without mutating `globalThis.localStorage`.

Both `createMemoryStorage` and `createWebStorage` serialize values with `JSON.stringify` on `set` and deserialize with `JSON.parse` on `get`. Non-JSON-serializable values (such as functions or symbols) fail fast with a `TypeError`, and every `get` returns an isolated clone.

## Atomic Persistence and Permissions in `FileStorage`

`FileStorage` bridges the synchronous `{ get, has, set, remove, clear, keys }` contract with asynchronous `node:fs/promises` I/O (zero `*Sync` calls):

1. `openFileStorage` / `load()` reads the target file asynchronously. `ENOENT` or whitespace-only content initializes an empty store; invalid JSON or non-plain-object JSON throws an `Error`.
2. Mutations update the in-memory `Map` synchronously and enqueue a serialized JSON snapshot on an internal promise queue.
3. Each queued write ensures the parent directory exists (`mkdir` with `recursive: true`), applies `chmod 0o700` to non-shared parent directories (skipping system roots such as `/`, `/tmp`, `/var/tmp`, `os.tmpdir()`, and `os.homedir()`), writes a unique temporary file (`${path}.tmp-${pid}-${seq}`) with `mode: 0o600`, `chmod`s the temp file to `0o600`, atomically `rename`s it onto `path`, and enforces `chmod 0o600` on `path`.
4. `flush()` drains pending writes and rethrows any recorded write error without leaving unhandled rejections. `reload()` awaits `flush()` and reloads from disk.
