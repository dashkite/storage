import fs from "node:fs/promises"
import os from "node:os"
import Path from "node:path"

defaultDirMode = 0o700
defaultFileMode = 0o600

normalizeKey = ( key ) ->
  if typeof key == "string" then key else String key

isPlainObject = ( value ) ->
  ( typeof value == "object" ) &&
    ( value? ) &&
    !( Array.isArray value )

isValidPath = ( path ) ->
  ( typeof path == "string" ) && ( path.trim().length > 0 )

isSharedRoot = ( dir ) ->
  resolved = Path.resolve dir
  rawRoots = [
    "/"
    "/tmp"
    "/private/tmp"
    "/var/tmp"
    "/private/var/tmp"
    os.tmpdir()
    os.homedir()
  ]
  roots = ( Path.resolve root for root in rawRoots )
  resolved in roots

serializeValue = ( key, value ) ->
  serialized = JSON.stringify value
  if !serialized?
    throw new TypeError "Value for key '#{ key }' is not JSON-serializable"
  serialized

parseStore = ( raw, path ) ->
  if raw.trim().length == 0
    new Map
  else
    parsed = try
      JSON.parse raw
    catch error
      msg = "Invalid JSON in storage file '#{ path }': #{ error.message }"
      throw new Error msg
    if !( isPlainObject parsed )
      throw new Error "Storage file '#{ path }' must contain a JSON object"
    next = new Map
    for [ key, value ] from Object.entries parsed
      if value?
        next.set key, ( serializeValue key, value )
    next

class FileStorage

  constructor: ( options = {}) ->
    {
      path
      dirMode = defaultDirMode
      fileMode = defaultFileMode
    } = options
    if !( isValidPath path )
      throw new Error "FileStorage requires a non-empty path string"
    @path = Path.resolve path
    @dirMode = dirMode
    @fileMode = fileMode
    @store = new Map
    @loaded = false
    @writeQueue = Promise.resolve()
    @pendingError = null
    @writeSeq = 0

  ensureLoaded: =>
    if !@loaded
      throw new Error "FileStorage is not loaded; call load() first"
    return

  snapshot: =>
    result = {}
    for [ key, serialized ] from @store.entries()
      result[ key ] = JSON.parse serialized
    "#{ JSON.stringify result, null, 2 }\n"

  writeSnapshot: ( serialized ) =>
    dir = Path.dirname @path
    await fs.mkdir dir,
      recursive: true
      mode: @dirMode
    if !( isSharedRoot dir )
      await fs.chmod dir, @dirMode
    @writeSeq += 1
    tempPath = "#{ @path }.tmp-#{ process.pid }-#{ @writeSeq }"
    try
      await fs.writeFile tempPath, serialized,
        encoding: "utf8"
        mode: @fileMode
      await fs.chmod tempPath, @fileMode
      await fs.rename tempPath, @path
      await fs.chmod @path, @fileMode
    catch error
      try
        await fs.rm tempPath, force: true
      catch
        undefined
      throw error
    return

  enqueueWrite: =>
    serialized = @snapshot()
    run = =>
      try
        await @writeSnapshot serialized
      catch error
        @pendingError ?= error
      return
    @writeQueue = @writeQueue.then run, run
    return

  load: =>
    raw = try
      await fs.readFile @path, "utf8"
    catch error
      if error?.code == "ENOENT"
        ""
      else
        throw error
    @store = parseStore raw, @path
    @loaded = true
    @

  get: ( key ) =>
    @ensureLoaded()
    item = @store.get ( normalizeKey key )
    if item? then JSON.parse item else null

  has: ( key ) =>
    @ensureLoaded()
    @store.has ( normalizeKey key )

  set: ( key, value ) =>
    @ensureLoaded()
    normalized = normalizeKey key
    if value?
      @store.set normalized, ( serializeValue normalized, value )
    else
      @store.delete normalized
    @enqueueWrite()
    undefined

  remove: ( key ) =>
    @ensureLoaded()
    if @store.delete ( normalizeKey key )
      @enqueueWrite()
    undefined

  clear: =>
    @ensureLoaded()
    @store.clear()
    @enqueueWrite()
    undefined

  keys: =>
    @ensureLoaded()
    Array.from @store.keys()

  flush: =>
    await @writeQueue
    if @pendingError?
      error = @pendingError
      @pendingError = null
      throw error
    return

  reload: =>
    await @flush()
    await @load()

openFileStorage = ( options ) ->
  storage = new FileStorage options
  await storage.load()
  storage

export {
  FileStorage
  openFileStorage
}
export default openFileStorage
