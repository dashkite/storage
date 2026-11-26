# Testing

The `@dashkite/storage` package is tested using `@dashkite/amen` and `@dashkite/assert` with zero mocks.

## Coverage

- `test/index.coffee`: Exercises `Storage`, `createMemoryStorage` (including `initial` seeding), `createWebStorage` (both null fallback and a Web Storage-compatible backing), defensive JSON cloning, `null`/`undefined` deletion, `remove`, `clear`, `keys`, and `TypeError` on non-JSON-serializable values.
- `test/file.coffee`: Exercises `@dashkite/storage/file` against real temporary directories created via `fs.mkdtemp`:
  - Path validation and uninitialized `FileStorage` guards.
  - `0o700` directory and `0o600` file permissions via `fs.stat`, plus shared-root protection verifying `isSharedRoot` preserves `os.tmpdir()` permissions while still enforcing `0o600` on files written directly inside `os.tmpdir()`.
  - Persistence across `flush()` and reopening fresh `openFileStorage` instances.
  - Defensive clone isolation, serialized concurrent mutations, and `clear()` persistence.
  - `reload()` draining pending writes and picking up external disk changes.
  - Rejection of corrupt or non-object JSON, acceptance of whitespace-only files, and write-error propagation via `flush()`.

## Running Tests and Linting

From the repository root:

```bash
pnpm test
npx genie lint
```
