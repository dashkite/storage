import assert from "@dashkite/assert"
import { test, success } from "@dashkite/amen"
import print from "@dashkite/amen-console"
import Storage, { createMemoryStorage, createWebStorage } from "../src"
import { createMemoryStorage as directMemory } from "../src/memory"
import { fileTests } from "./file"

makeWebBacking = ->
  entries = new Map
  backing =
    key: ( index ) ->
      allKeys = Array.from entries.keys()
      allKeys[ index ] ? null
    getItem: ( k ) -> if entries.has k then entries.get k else null
    setItem: ( k, v ) -> entries.set k, String v
    removeItem: ( k ) -> entries.delete k
    clear: -> entries.clear()
  Object.defineProperty backing, "length",
    get: -> entries.size
  backing

exerciseStorage = ( label, makeStore ) ->
  test label, [

    test "round-trips values and reports missing keys as null", ->
      store = makeStore()
      assert.equal null, ( store.get "missing" )
      assert.equal false, ( store.has "missing" )

      store.set "text", "hello"
      store.set "zero", 0
      store.set "flag", false
      store.set "obj", { nested: [ 1, 2, 3 ]}

      assert.equal "hello", ( store.get "text" )
      assert.equal 0, ( store.get "zero" )
      assert.equal false, ( store.get "flag" )
      assert.equal true, ( store.has "flag" )
      assert.equal true, ( store.has "zero" )
      assert.deepEqual { nested: [ 1, 2, 3 ]}, ( store.get "obj" )

    test "deletes on null, undefined, remove, and clear", ->
      store = makeStore()
      store.set "a", 1
      store.set "b", 2
      store.set "c", 3
      sortedKeys = store.keys().sort()
      assert.deepEqual [ "a", "b", "c" ], sortedKeys

      store.set "a", null
      store.set "b", undefined
      assert.equal false, ( store.has "a" )
      assert.equal null, ( store.get "a" )
      assert.equal false, ( store.has "b" )

      store.remove "c"
      assert.equal false, ( store.has "c" )
      assert.deepEqual [], store.keys()

      store.set "x", { ok: true }
      store.set "y", [ 1, 2 ]
      store.clear()
      assert.deepEqual [], store.keys()
      assert.equal null, ( store.get "x" )

    test "isolates stored values via defensive cloning", ->
      store = makeStore()
      expected = { items: [ "one" ], meta: { count: 1 }}
      original = { items: [ "one" ], meta: { count: 1 }}
      store.set "data", original
      original.items.push "two"
      original.meta.count = 99

      fetched = store.get "data"
      assert.deepEqual expected, fetched
      fetched.items.push "three"
      after = store.get "data"
      assert.deepEqual expected, after

    test "rejects non-JSON-serializable values", ->
      store = makeStore()
      assert.throws -> store.set "fn", -> 1

  ]

do ->

  print await test "Storage", [

    exerciseStorage "Default Storage", ->
      Storage.clear()
      Storage

    exerciseStorage "createMemoryStorage", ->
      createMemoryStorage()

    test "createMemoryStorage seeds initial entries with cloning", ->
      seed = { config: { theme: "dark" }, dropped: null }
      store = directMemory seed
      seed.config.theme = "light"
      assert.deepEqual { theme: "dark" }, ( store.get "config" )
      assert.equal false, ( store.has "dropped" )

    exerciseStorage "createWebStorage fallback", ->
      createWebStorage null

    exerciseStorage "createWebStorage with Web Storage backing", ->
      createWebStorage makeWebBacking()

    fileTests

  ]

  process.exit if success then 0 else 1
