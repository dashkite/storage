# Storage Recipes

## Storing and Retrieving Basic Preferences

```coffeescript
import Storage from "@dashkite/storage"

Storage.set "theme", "dark"
currentTheme = Storage.get "theme"
```

1. Choose a key name and call `Storage.set` with a JSON-serializable value.
2. Call `Storage.get` with the same key to retrieve the parsed value (`null` when absent).

## Managing Complex Application State with Defensive Isolation

`Storage.set` and `Storage.get` serialize and parse via JSON, ensuring mutating the original input or a returned object never corrupts stored state.

```coffeescript
import { createMemoryStorage } from "@dashkite/storage/memory"

store = createMemoryStorage()
state = { favorites: [ 1, 2, 3 ], lastLogin: "2026-11-25T00:00:00Z" }
store.set "app-state", state

loaded = store.get "app-state"
loaded.favorites.push 99
# stored value remains [ 1, 2, 3 ]
```

## Conditionally Purging and Clearing Storage Keys

```coffeescript
import Storage from "@dashkite/storage"

if Storage.has "temporary-data"
  Storage.remove "temporary-data"

# implicit deletion via null or undefined
Storage.set "session-id", null

# remove all keys
Storage.clear()
```

## Persisting Credentials or State on Disk in Node.js

Use `@dashkite/storage/file` for Node.js CLI or server workflows that need synchronous read/write operations backed by durable atomic JSON files with restrictive `0o700` / `0o600` permissions.

```coffeescript
import Path from "node:path"
import os from "node:os"
import { openFileStorage } from "@dashkite/storage/file"

credentialsPath = Path.join os.homedir(), ".kite", "credentials.json"
store = await openFileStorage { path: credentialsPath }

store.set "session", { identity: "alice@acme.org" }
await store.flush()
```

1. Open the store with `await openFileStorage { path }` so existing state is loaded and validated before synchronous operations run.
2. Perform synchronous `get`, `has`, `set`, `remove`, `clear`, and `keys` calls.
3. Call `await store.flush()` before exiting the process to ensure all queued atomic writes have completed on disk.
4. Call `await store.reload()` when refreshing state after external disk updates.
