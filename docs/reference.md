# Storage Reference

## Storage Interface

All storage adapters (`Storage`, `createMemoryStorage`, `createWebStorage`, and `FileStorage`) expose the same synchronous JSON key-value methods.

### get

$get: key \to value$

Retrieves and parses the value associated with `key`, returning a fresh JSON-cloned value so caller mutations do not affect stored state. Returns `null` if `key` is absent.

```coffeescript
import Storage from "@dashkite/storage"

assert.deepEqual { theme: "dark" }, ( Storage.get "preferences" )
```

### has

$has: key \to boolean$

Returns `true` if `key` exists in the active store, or `false` otherwise.

```coffeescript
import Storage from "@dashkite/storage"

assert.equal true, ( Storage.has "preferences" )
```

### set

$set: key, value \to \emptyset$

Serializes `value` as JSON and stores it under `key`. Passing `null` or `undefined` deletes `key` (equivalent to `remove`). Throws a `TypeError` if `value` is not JSON-serializable.

```coffeescript
import Storage from "@dashkite/storage"

Storage.set "preferences", { theme: "dark" }
```

### remove

$remove: key \to \emptyset$

Deletes `key` and its stored value from the active store.

```coffeescript
import Storage from "@dashkite/storage"

Storage.remove "preferences"
assert.equal false, ( Storage.has "preferences" )
```

### clear

$clear: \emptyset \to \emptyset$

Removes all keys from the active store.

```coffeescript
import Storage from "@dashkite/storage"

Storage.clear()
assert.deepEqual [], Storage.keys()
```

### keys

$keys: \emptyset \to [ string ]$

Returns an array of all keys currently present in the store.

```coffeescript
import Storage from "@dashkite/storage"

Storage.set "a", 1
assert.deepEqual [ "a" ], Storage.keys()
```

## Adapters and Subpath Exports

### createMemoryStorage (`@dashkite/storage`, `@dashkite/storage/memory`)

$createMemoryStorage: initial? \to Store$

Creates an isolated in-memory store backed by a `Map` of serialized JSON strings. Any `initial` object entries are defensively cloned on initialization; `null` or `undefined` entries are omitted.

```coffeescript
import { createMemoryStorage } from "@dashkite/storage/memory"

store = createMemoryStorage { theme: "dark" }
```

### createWebStorage (`@dashkite/storage`)

$createWebStorage: backing? \to Store$

Wraps a Web Storage-compatible `backing` (`getItem`, `setItem`, `removeItem`, and optionally `clear`, `length`, `key`), defaulting to `globalThis.localStorage`. If no valid Web Storage `backing` is available, falls back to `createMemoryStorage()`.

```coffeescript
import { createWebStorage } from "@dashkite/storage"

store = createWebStorage()
```

### openFileStorage & FileStorage (`@dashkite/storage/file`)

$openFileStorage: \{ path, dirMode?, fileMode? \} \dashrightarrow FileStorage$

Node-only adapter (`"exports": { "./file": { "node": "./build/node/src/file.js" } }`) using `node:fs/promises`, `node:path`, and `node:os`.

- `path`: Required non-empty path string to the JSON backing file.
- `dirMode`: Directory permission mode (default `0o700`), enforced on non-shared parent directories.
- `fileMode`: File permission mode (default `0o600`), enforced on temporary and target files.

`openFileStorage` instantiates `FileStorage` and awaits `load()`. Missing (`ENOENT`) or whitespace-only files initialize an empty store; corrupt JSON or non-plain-object JSON values (arrays, primitives, `null`) throw an `Error`. Calling synchronous store methods on an unloaded `FileStorage` instance throws an `Error`.

#### load

$load: \emptyset \dashrightarrow FileStorage$

Reads and parses the backing JSON file into memory and marks the instance as loaded.

#### flush

$flush: \emptyset \dashrightarrow \emptyset$

Awaits all queued atomic disk writes and propagates any write error encountered.

#### reload

$reload: \emptyset \dashrightarrow FileStorage$

Awaits `flush()` and re-reads the backing file from disk to refresh the in-memory cache.
