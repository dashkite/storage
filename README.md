# Storage

*Uniform JSON key-value storage for browser, in-memory, and Node.js file backends*

[![Hippocratic License HL3-CORE](https://img.shields.io/static/v1?label=Hippocratic%20License&message=HL3-CORE&labelColor=5e2751&color=bc8c3d)](https://firstdonoharm.dev/version/3/0/core.html)

The `@dashkite/storage` package provides a uniform synchronous JSON key-value storage interface (`get`, `has`, `set`, `remove`, `clear`, `keys`) across browser `localStorage`, isolated in-memory stores, and a configurable file-backed Node.js adapter.

## Features

- Wraps Web Storage (`localStorage`) with automatic JSON serialization and defensive cloning.
- Falls back safely to an isolated in-memory store when `localStorage` is unavailable.
- Exports `createMemoryStorage` (`@dashkite/storage/memory`) and `createWebStorage` (`@dashkite/storage`) with zero `node:*` dependencies for browser builds.
- Provides `@dashkite/storage/file` (`openFileStorage`, `FileStorage`) as a Node-only subpath export with `0o700` directory and `0o600` file permissions, serialized atomic temp-file writes, `flush()`, and `reload()`.

## Installation

```bash
pnpm install @dashkite/storage
```

## Usage

### Browser and In-Memory Storage

```coffeescript
import Storage, { createMemoryStorage } from "@dashkite/storage"

# store a complex object using the default Storage adapter
Storage.set "developer-preferences",
  theme: "dark"
  notifications: true

# retrieve a cloned copy of the object
preferences = Storage.get "developer-preferences"

# check key existence and clean up
if Storage.has "developer-preferences"
  Storage.remove "developer-preferences"

# isolated in-memory store for tests or ephemeral state
memory = createMemoryStorage { theme: "light" }
```

### File-Backed Storage (Node.js)

```coffeescript
import { openFileStorage } from "@dashkite/storage/file"

store = await openFileStorage { path: "/path/to/app/credentials.json" }
store.set "identity", "alice@acme.org"
await store.flush()
```

## Other Resources

- [Reference Documentation](docs/reference.md)
- [Usage Guides](docs/recipes.md)
- [Technical Notes](docs/technical-notes.md)
- [Testing](docs/testing.md)
