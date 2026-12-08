-- Tree classification, ignition and burn damage. Only entities classified as
-- trees are ever damaged.
local burn = {}

local FLAME = "agrisprayer-mk-tree-flame"
local EFFECT_ID = "agrisprayer-mk-tree-burn"
local PLANTS_SETTING = "agrisprayer-mk-tree-burn-plants"

local DAMAGE_TYPE = "fire"
local RADIUS = 2.5

-- Hits of vanilla-sized damage per tick: a higher rate, not a bigger hit. Each
-- tree picks a rate between these two when it catches, derived from its
-- position so it is deterministic for every client. The fraction carries
-- between ticks.
local BURN_RATE_MIN = 1.5
local BURN_RATE_MAX = 2.5
local BURN_INTERVAL = 1
local BURN_DURATION = 300
burn.BURN_INTERVAL = BURN_INTERVAL

-- Prototype types that are trees by definition.
local TYPES_TREES = { "tree" }
local TYPES_TREES_PLANTS = { "tree", "plant" }

-- Scenery types a modded tree may legitimately use. Anything else is never
-- considered by the name-based fallback, so a building cannot be selected no
-- matter what it is called or what it drops when mined.
local TYPES_EXTRA_TREES = {
  ["simple-entity"] = true,
  ["simple-entity-with-owner"] = true,
  ["simple-entity-with-force"] = true
}

-- Entities that are not prototype type "tree" are only treated as trees when
-- they are scenery, their name/order/group/subgroup contains "tree" or "stump"
-- as a whole word, AND mining them yields something wood-like. All three
-- conditions are required; a building fails the first one outright.
local TREE_KEYWORDS = { "tree", "stump" }
local WOOD_KEYWORDS = { "wood" }

-- Landing particles are dense (up to 200 per second at cooldown 0.3).
-- Collapse them onto a coarse grid so one spot is only queried once per tick.
local CELL_SIZE = 4
local FIRE_INTERVAL = 6

local last_tick = -1
local last_flame_tick = -1000
local stamped = {}

local function cell_key(position)
  return math.floor(position.x / CELL_SIZE) .. "|" .. math.floor(position.y / CELL_SIZE)
end

local function contains_keyword(text, keywords)
  if not text then return false end
  text = string.lower(text)
  for i = 1, #keywords do
    if string.find(text, keywords[i], 1, true) then return true end
  end
  return false
end

--- True if "tree" or "stump" is a whole word in the label, so
--- "fastwood-forestry" does not match but "tree-01" and "probe-tree" do.
local function has_tree_token(label)
  local normalized = "|" .. string.gsub(label, "[^%a%d]", "|") .. "|"
  return string.find(normalized, "|tree|", 1, true) ~= nil
    or string.find(normalized, "|stump|", 1, true) ~= nil
end

-- Tree classification -------------------------------------------------------

local function drops_wood(prototype)
  local mineable = prototype.mineable_properties
  if not mineable or not mineable.minable then return false end
  local products = mineable.products
  if not products then return false end
  for i = 1, #products do
    local product_name = products[i].name
    if product_name and contains_keyword(product_name, WOOD_KEYWORDS) then
      return true
    end
  end
  return false
end

--- Rebuild the cached classification of "tree-like but not type tree" entities.
---
--- Runs once per game start and once whenever the mod set changes, never in a
--- hot path. Every entity prototype in the game is inspected:
---
---   * type "tree" is definitive and needs no cache
---   * type "plant" is the Space Age crops, handled separately (opt-in setting)
---   * anything else is a candidate only if its name, order, group or subgroup
---     mentions a tree (or stump) and its mining products mention wood.
function burn.rebuild_tree_cache()
  local names = {}
  local set = {}
  local entity_prototypes = prototypes.entity

  -- Any prototype in a modpack may be exotic enough to make one of these
  -- lookups unhappy. A failure here must never break the save: fall back to
  -- "type tree only", which is still fully correct for vanilla-style trees.
  local ok = pcall(function()
    for name, prototype in pairs(entity_prototypes or {}) do
      local kind = prototype.type
      if kind ~= "tree" and kind ~= "plant" and TYPES_EXTRA_TREES[kind] then
        local label = table.concat({
          name,
          prototype.order or "",
          tostring(prototype.group or ""),
          tostring(prototype.subgroup or "")
        }, "|")
        if has_tree_token(label) and drops_wood(prototype) then
          names[#names + 1] = name
          set[name] = true
        end
      end
    end
  end)

  if not ok then
    log("[agrisprayer-mk-tree] tree classification fell back to type \"tree\" only")
    names = {}
    set = {}
  end

  table.sort(names)
  storage.extra_tree_names = names
  storage.extra_tree_set = set

  if #names > 0 then
    log("[agrisprayer-mk-tree] extra tree-like entities: " .. table.concat(names, ", "))
  end
  return #names
end

local function is_burnable(entity, burn_plants)
  local kind = entity.type
  if kind == "tree" then return true end
  if kind == "plant" then return burn_plants end
  local set = storage.extra_tree_set
  if set == nil or set[entity.name] ~= true then return false end
  -- second gate: even if a name reached the set, only scenery may be burned
  return TYPES_EXTRA_TREES[kind] == true
end

-- Burn ----------------------------------------------------------------------

--- The vanilla tree fire's damage per tick, read from the mod data the
--- prototype stage copied out of fire-flame-on-tree.
local function native_tree_fire_damage()
  if storage.native_damage then return storage.native_damage end
  local value = 35 / 60
  local mod_data = prototypes.mod_data and prototypes.mod_data["agrisprayer-mk-tree"]
  local data = mod_data and mod_data.data
  if data and type(data.tree_fire_damage) == "number" and data.tree_fire_damage > 0 then
    value = data.tree_fire_damage
  end
  storage.native_damage = value
  return value
end

-- Trees are static scenery and mostly have no unit_number, so the burn list is a
-- plain array keyed by entity identity. It only ever holds the handful of trees
-- currently alight, so the linear duplicate check is cheaper than any map.
local function ignite(tree, force, cause)
  local burning = storage.burning
  if not burning then
    burning = {}
    storage.burning = burning
  end

  for i = 1, #burning do
    local record = burning[i]
    if record.entity == tree then
      record.ticks = BURN_DURATION
      return false
    end
  end

  local spread = BURN_RATE_MAX - BURN_RATE_MIN
  local sample = (math.floor(tree.position.x * 100) * 7919
    + math.floor(tree.position.y * 100) * 104729) % 1000

  burning[#burning + 1] = {
    entity = tree,
    ticks = BURN_DURATION,
    rate = BURN_RATE_MIN + spread * (sample / 1000),
    force = force,
    cause = cause
  }
  return true
end

--- Every tick, burn every tree that is on fire.
function burn.on_burn_tick()
  local burning = storage.burning
  if not burning or #burning == 0 then return end

  local damage = native_tree_fire_damage()
  local neutral = game.forces.neutral

  for i = #burning, 1, -1 do
    local record = burning[i]
    local tree = record.entity
    if not (tree and tree.valid) then
      burning[i] = burning[#burning]
      burning[#burning] = nil
    else
      local cause = record.cause
      if cause and not cause.valid then
        cause = nil
        record.cause = nil
      end
      local force = record.force
      if not (force and force.valid) then force = neutral end

      record.credit = (record.credit or 0) + (record.rate or BURN_RATE_MAX)
      local hits = math.floor(record.credit)
      record.credit = record.credit - hits
      -- source is left nil: `cause` is what shows up as the killer.
      for _ = 1, hits do
        tree.damage(damage, force, DAMAGE_TYPE, nil, cause)
        if not tree.valid then break end
      end
      record.ticks = record.ticks - BURN_INTERVAL
      if record.ticks <= 0 or not tree.valid then
        burning[i] = burning[#burning]
        burning[#burning] = nil
      end
    end
  end
end

--- Set every tree within RADIUS of `position` alight.
--- Returns the number of trees that caught fire on this call.
function burn.damage_at(surface, position, cause)
  if cause and not cause.valid then cause = nil end
  local force = (cause and cause.force) or game.forces.neutral

  local plant_setting = settings.global[PLANTS_SETTING]
  local burn_plants = plant_setting ~= nil and plant_setting.value or false

  local filter = {
    type = burn_plants and TYPES_TREES_PLANTS or TYPES_TREES,
    position = position,
    radius = RADIUS
  }
  local trees = surface.find_entities_filtered(filter)

  -- Trees that some mod implemented as scenery instead of type "tree".
  local extra = storage.extra_tree_names
  if extra and #extra > 0 then
    local more = surface.find_entities_filtered({
      name = extra,
      position = position,
      radius = RADIUS
    })
    for i = 1, #more do
      trees[#trees + 1] = more[i]
    end
  end

  local ignited = 0
  for i = 1, #trees do
    local tree = trees[i]
    -- Belt and braces: never damage a prototype the classifier did not accept.
    if tree.valid and is_burnable(tree, burn_plants) then
      if ignite(tree, force, cause) then
        -- the first lick of flame lands immediately, the rest is burn time
        tree.damage(native_tree_fire_damage(), force, DAMAGE_TYPE, nil, cause)
        ignited = ignited + 1
      end
    end
  end
  return ignited
end

--- Put a cosmetic fire on the ground, but never more than one per spot and
--- never more than ten per second.
function burn.spawn_flame(surface, position)
  if surface.count_entities_filtered({
    name = FLAME,
    position = position,
    radius = 1.5
  }) > 0 then
    return
  end
  surface.create_entity({ name = FLAME, position = position })
end

-- Events --------------------------------------------------------------------

--- Handler for defines.events.on_script_trigger_effect.
function burn.on_trigger(event)
  if event.effect_id ~= EFFECT_ID then return end

  local position = event.target_position or event.source_position
  if not position then return end

  if event.tick ~= last_tick then
    last_tick = event.tick
    stamped = {}
  end
  local key = cell_key(position)
  if stamped[key] then return end
  stamped[key] = true

  local surface = game.get_surface(event.surface_index)
  if not surface then return end

  local ignited = burn.damage_at(surface, position, event.cause_entity)
  if ignited > 0 and event.tick - last_flame_tick >= FIRE_INTERVAL then
    last_flame_tick = event.tick
    burn.spawn_flame(surface, position)
  end
end

function burn.on_init()
  storage.burning = {}
  storage.native_damage = nil
  burn.rebuild_tree_cache()
end

function burn.on_configuration_changed()
  storage.burning = storage.burning or {}
  storage.native_damage = nil
  burn.rebuild_tree_cache()
end

return burn





