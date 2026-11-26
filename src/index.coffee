import { createMemoryStorage } from "./memory"

normalizeKey = ( key ) ->
  if typeof key == "string" then key else String key

serializeValue = ( key, value ) ->
  serialized = JSON.stringify value
  if !serialized?
    throw new TypeError "Value for key '#{ key }' is not JSON-serializable"
  serialized

getDefaultBacking = ->
  try
    globalThis?.localStorage
  catch
    null

isWebStorage = ( backing ) ->
  try
    ( backing? ) &&
      ( typeof backing.getItem == "function" ) &&
      ( typeof backing.setItem == "function" ) &&
      ( typeof backing.removeItem == "function" )
  catch
    false

readWebKeys = ( backing ) ->
  if ( typeof backing.length == "number" ) &&
      ( typeof backing.key == "function" )
    result = []
    index = 0
    while index < backing.length
      key = backing.key index
      if key? then result.push key
      index += 1
    result
  else if typeof backing.keys == "function"
    Array.from backing.keys()
  else
    []

createWebStorage = ( backing = getDefaultBacking() ) ->
  if !( isWebStorage backing )
    createMemoryStorage()
  else
    get = ( key ) ->
      item = backing.getItem ( normalizeKey key )
      if item? then JSON.parse item else null

    has = ( key ) ->
      ( backing.getItem ( normalizeKey key ))?

    set = ( key, value ) ->
      normalized = normalizeKey key
      if value?
        backing.setItem normalized, ( serializeValue normalized, value )
      else
        backing.removeItem normalized
      undefined

    remove = ( key ) ->
      backing.removeItem ( normalizeKey key )
      undefined

    keys = ->
      readWebKeys backing

    clear = ->
      if typeof backing.clear == "function"
        backing.clear()
      else
        for key in keys()
          backing.removeItem key
      undefined

    { get, has, set, remove, clear, keys }

Storage = createWebStorage()

export default Storage
export {
  createMemoryStorage
  createWebStorage
}
