import fs from "node:fs/promises"
import os from "node:os"
import Path from "node:path"
import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"
import { FileStorage, openFileStorage } from "../src/file"

withTempDir = ( fn ) ->
  tmpRoot = await fs.mkdtemp ( Path.join os.tmpdir(), "storage-test-" )
  try
    await fn tmpRoot
  finally
    await fs.rm tmpRoot, { recursive: true, force: true }

fileTests = test "FileStorage (@dashkite/storage/file)", [

  test "validates path and uninitialized state", ->
    await assert.rejects -> openFileStorage { path: "" }
    await assert.rejects -> openFileStorage { path: "   " }
    await assert.rejects -> openFileStorage {}
    unloaded = new FileStorage { path: "/tmp/unused-storage-check.json" }
    assert.throws -> unloaded.get "key"
    assert.throws -> unloaded.has "key"
    assert.throws -> unloaded.set "key", "value"
    assert.throws -> unloaded.remove "key"
    assert.throws -> unloaded.clear()
    assert.throws -> unloaded.keys()

  test "enforces 0o700 dir and 0o600 file permissions", ->
    await withTempDir ( tmpRoot ) ->
      secureDir = Path.join tmpRoot, "secure"
      await fs.mkdir secureDir, { mode: 0o755 }
      await fs.chmod secureDir, 0o755
      filePath = Path.join secureDir, "credentials.json"
      store = await openFileStorage { path: filePath }
      store.set "identity", "alice@acme.org"
      await store.flush()

      dirStat = await fs.stat secureDir
      fileStat = await fs.stat filePath
      assert.equal 0o700, ( dirStat.mode & 0o777 )
      assert.equal 0o600, ( fileStat.mode & 0o777 )

  test "preserves os.tmpdir() mode while enforcing 0o600 on file", ->
    tmpDir = os.tmpdir()
    beforeStat = await fs.stat tmpDir
    filePath = Path.join tmpDir,
      "dashkite-storage-shared-root-#{ process.pid }-#{ Date.now() }.json"
    try
      store = await openFileStorage { path: filePath }
      store.set "identity", "alice@acme.org"
      await store.flush()

      afterStat = await fs.stat tmpDir
      fileStat = await fs.stat filePath
      assert.equal beforeStat.mode, afterStat.mode
      assert.equal 0o600, ( fileStat.mode & 0o777 )
    finally
      await fs.rm filePath, { force: true }
      await fs.rm "#{ filePath }.tmp-#{ process.pid }-1", { force: true }

  test "persists across flush and reopen with defensive cloning", ->
    await withTempDir ( tmpRoot ) ->
      filePath = Path.join tmpRoot, "nested", "store.json"
      store = await openFileStorage { path: filePath }
      payload = { user: { name: "Alice" }, roles: [ "admin" ]}
      expected = { user: { name: "Alice" }, roles: [ "admin" ]}
      store.set "session", payload
      payload.user.name = "Mutated"
      payload.roles.push "evil"

      retrieved = store.get "session"
      assert.deepEqual expected, retrieved
      retrieved.user.name = "Changed"
      assert.equal "Alice", ( store.get "session" ).user.name

      await store.flush()

      reopened = await openFileStorage { path: filePath }
      assert.equal true, ( reopened.has "session" )
      persisted = reopened.get "session"
      assert.deepEqual expected, persisted
      assert.equal null, ( reopened.get "missing" )

  test "serializes concurrent mutations and persists clear", ->
    await withTempDir ( tmpRoot ) ->
      filePath = Path.join tmpRoot, "concurrent", "data.json"
      store = await openFileStorage { path: filePath }
      store.set "a", 1
      store.set "b", 2
      store.set "c", 3
      store.remove "b"
      store.set "d", null
      await store.flush()

      reopened = await openFileStorage { path: filePath }
      keys = reopened.keys().sort()
      assert.deepEqual [ "a", "c" ], keys
      assert.equal 1, ( reopened.get "a" )
      assert.equal false, ( reopened.has "b" )
      assert.equal 3, ( reopened.get "c" )

      reopened.clear()
      assert.deepEqual [], reopened.keys()
      await reopened.flush()

      afterClear = await openFileStorage { path: filePath }
      assert.deepEqual [], afterClear.keys()
      assert.equal null, ( afterClear.get "a" )

  test "reloads external updates after draining pending writes", ->
    await withTempDir ( tmpRoot ) ->
      filePath = Path.join tmpRoot, "reload", "data.json"
      store = await openFileStorage { path: filePath }
      store.set "first", 1
      await store.reload()
      assert.equal 1, ( store.get "first" )

      rawJson = JSON.stringify { external: "ok" }
      await fs.writeFile filePath, rawJson, "utf8"
      await store.reload()
      assert.equal null, ( store.get "first" )
      assert.equal "ok", ( store.get "external" )

  test "rejects corrupt or non-object JSON and accepts whitespace", ->
    await withTempDir ( tmpRoot ) ->
      wsPath = Path.join tmpRoot, "whitespace.json"
      await fs.writeFile wsPath, "  \n\t ", "utf8"
      wsStore = await openFileStorage { path: wsPath }
      assert.deepEqual [], wsStore.keys()

      for badContent in [ "{not valid", "[]", "\"str\"", "123", "null" ]
        badPath = Path.join tmpRoot, "bad.json"
        await fs.writeFile badPath, badContent, "utf8"
        await assert.rejects -> openFileStorage { path: badPath }
      return

  test "propagates write errors via flush", ->
    await withTempDir ( tmpRoot ) ->
      dir = Path.join tmpRoot, "errdir"
      filePath = Path.join dir, "store.json"
      store = await openFileStorage { path: filePath }
      store.set "initial", "ok"
      await store.flush()
      await fs.rm filePath
      await fs.mkdir filePath
      await fs.writeFile ( Path.join filePath, "keep" ), "x", "utf8"
      store.set "key", "value"
      await assert.rejects -> store.flush()

]

export default fileTests
export { fileTests }
