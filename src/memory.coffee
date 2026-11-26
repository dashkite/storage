normalizeKey = ( key ) ->
  if typeof key == "string" then key else String key

serializeValue = ( key, value ) ->
  serialized = JSON.stringify value
  if !serialized?
    throw new TypeError "Value for key '#{ key }' is not JSON-serializable"
  serialized

createMemoryStorage = ( initial = {}) ->
  store = new Map

  get = ( key ) ->
    item = store.get ( normalizeKey key )
    if item? then JSON.parse item else null

  has = ( key ) ->
    store.has ( normalizeKey key )

  set = ( key, value ) ->
    normalized = normalizeKey key
    if value?
      store.set normalized, ( serializeValue normalized, value )
    else
      store.delete normalized
    undefined

  remove = ( key ) ->
    store.delete ( normalizeKey key )
    undefined

  clear = ->
    store.clear()
    undefined

  keys = ->
    Array.from store.keys()

  if initial?
    for [ key, value ] from Object.entries initial
      set key, value

  { get, has, set, remove, clear, keys }

export default createMemoryStorage
export { createMemoryStorage }
