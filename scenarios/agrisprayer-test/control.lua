-- End to end test for Agrisprayer Mk Tree.
--
-- Run with:
--   Factorio.exe --test-scenario agrisprayer-mk-tree/agrisprayer-test --test-ticks 900
--
-- The tests/probe-tree mod is required; tools/dev-test.ps1 installs it.
--
-- What it proves:
--   1. the prototypes exist, the gun is craftable, the fuel injector is gone
--   2. a character firing the real gun with real Biocide burns trees
--   3. the burn is damage over time, not a single frame
--   4. a wooden chest at ground zero takes no damage
--   5. trees outside the burn radius take no damage
--   6. Biocide holds 100x a vanilla flamethrower canister and drains as it fires
--   7. a modded scenery tree is recognised and burned
--   8. a modded "tree farm" that drops iron is NOT burned

local burn = require("__agrisprayer-mk-tree__/scripts/burn")

local failures = {}
local events = 0
local fire_seen = false
local max_burning = 0

local function check(ok, message)
  local line = (ok and "ok   " or "FAIL ") .. message
  log(line)
  if not ok then failures[#failures + 1] = line end
end

local surface
local character
local guns
local ammo
local aim_a
local rig_a
local aim_p
local rig_p
local phase = "setup"
local shot_start = 0
local shot_stop = 0

local function burning_count()
  return remote.call("agrisprayer-mk-tree", "burning_count")
end

local function tree_names()
  return remote.call("agrisprayer-mk-tree", "tree_entity_names")
end

local function listed(list, value)
  for i = 1, #list do
    if list[i] == value then return true end
  end
  return false
end

local function ring(center, radius, count)
  local out = {}
  for i = 0, count - 1 do
    local a = (i / count) * 2 * math.pi
    out[#out + 1] = { center.x + math.cos(a) * radius, center.y + math.sin(a) * radius }
  end
  return out
end

local function find_origin()
  for i = 0, 500 do
    local radius = 48 + i * 12
    local a = (i * 2.399963) % (2 * math.pi)
    local p = { x = math.floor(math.cos(a) * radius), y = math.floor(math.sin(a) * radius) }
    surface.request_to_generate_chunks(p, 3)
    surface.force_generate_chunk_requests()
    if surface.can_place_entity({ name = "wooden-chest", position = p }) then
      return p
    end
  end
end

local function clear_area(center, radius)
  local area = {
    { center.x - radius, center.y - radius },
    { center.x + radius, center.y + radius }
  }
  for _, t in pairs({ "tree", "simple-entity", "cliff" }) do
    for _, e in pairs(surface.find_entities_filtered({ area = area, type = t })) do
      e.destroy()
    end
  end
end

local function build_rig(center)
  local built = { inner = {}, outer = {}, chests = {} }

  local chest = surface.create_entity({ name = "wooden-chest", position = center, force = "neutral" })
  if chest then built.chests[#built.chests + 1] = chest end

  for _, o in ipairs(ring(center, 1.6, 10)) do
    local tree = surface.create_entity({ name = "tree-01", position = { o[1], o[2] }, force = "neutral" })
    if tree then built.inner[#built.inner + 1] = tree end
  end
  for _, o in ipairs(ring(center, 4.5, 12)) do
    local tree = surface.create_entity({ name = "tree-01", position = { o[1], o[2] }, force = "neutral" })
    if tree then built.outer[#built.outer + 1] = tree end
  end

  return built
end

local function build_probe_rig(center)
  local built = { trees = {}, chests = {}, farms = {}, containers = {} }

  local chest = surface.create_entity({ name = "wooden-chest", position = center, force = "neutral" })
  if chest then built.chests[#built.chests + 1] = chest end

  local farm = surface.create_entity({ name = "probe-tree-farm", position = { center.x, center.y + 1.2 }, force = "neutral" })
  if farm then built.farms[#built.farms + 1] = farm end

  -- container named "tree" that drops wood: name and drops both pass, only the
  -- prototype type disqualifies it
  local probe_chest = surface.create_entity({ name = "probe-tree-chest", position = { center.x, center.y - 1.2 }, force = "neutral" })
  if probe_chest then built.containers[#built.containers + 1] = probe_chest end

  for _, o in ipairs(ring(center, 2.2, 6)) do
    local tree = surface.create_entity({ name = "probe-tree", position = { o[1], o[2] }, force = "neutral" })
    if tree then built.trees[#built.trees + 1] = tree end
  end

  return built
end

local function count_hit(list)
  local damaged, dead = 0, 0
  for _, entity in ipairs(list) do
    if entity.valid then
      if entity.health < entity.max_health then damaged = damaged + 1 end
    else
      dead = dead + 1
    end
  end
  return damaged, dead
end

local function untouched(list)
  for _, entity in ipairs(list) do
    if not entity.valid then return false end
    if entity.health < entity.max_health then return false end
  end
  return true
end

local function chests_intact(built)
  for _, chest in ipairs(built.chests) do
    if not chest.valid then return false end
    if chest.health < chest.max_health then return false end
  end
  return true
end

local function setup()
  surface = game.surfaces[1]
  local origin = find_origin()
  if not origin then
    check(false, "could not find a buildable test spot")
    return false
  end

  clear_area(origin, 18)
  aim_a = origin
  rig_a = build_rig(origin)
  check(#rig_a.inner >= 8, "inner ring placed " .. #rig_a.inner .. " trees")
  check(#rig_a.outer >= 10, "outer ring placed " .. #rig_a.outer .. " trees")
  check(#rig_a.chests == 1, "control chest placed")

  local player = game.players[1]
  if not player then
    player = game.create_player({ name = "agrisprayer-tester" })
  end

  character = player.character
  if not character then
    character = surface.create_entity({ name = "character", position = { origin.x + 1, origin.y + 1 }, force = player.force })
    if character then player.character = character end
  end
  if not character then
    check(false, "no character available")
    return false
  end

  character.teleport({ x = origin.x + 6, y = origin.y })
  character.get_inventory(defines.inventory.character_main).clear()

  guns = character.get_inventory(defines.inventory.character_guns)
  ammo = character.get_inventory(defines.inventory.character_ammo)

  guns[1].set_stack({ name = "agrisprayer-mk-tree", count = 1 })
  ammo[1].set_stack({ name = "agrisprayer-mk-tree-biocide", count = 1 })

  check(guns[1].valid_for_read and guns[1].name == "agrisprayer-mk-tree", "gun equipped")
  check(ammo[1].valid_for_read and ammo[1].name == "agrisprayer-mk-tree-biocide", "Biocide loaded")
  check(ammo[1].ammo == 10000, "Biocide has a full 10 000 shot magazine")
  return true
end

local function evaluate_burst()
  local damaged, dead = count_hit(rig_a.inner)
  check(dead + damaged >= #rig_a.inner - 1,
    "weapon burned the inner ring (dead " .. dead .. ", damaged " .. damaged .. " of " .. #rig_a.inner .. ")")
  check(dead > 0, "weapon killed at least one tree")
  check(max_burning > 0, "trees caught fire and burned over time (peak " .. max_burning .. " alight)")
  check(burning_count() == 0, "everything that caught fire has burned out")
  check(untouched(rig_a.outer), "trees outside the burn radius were untouched")
  check(chests_intact(rig_a), "control chest at ground zero took no damage")
  check(fire_seen, "green fire appeared on the burning trees")
  check(events > 100, "the stream produced " .. events .. " landing events")
  check(ammo[1].valid_for_read and ammo[1].ammo < 10000,
    "the Biocide magazine drained to " .. tostring(ammo[1].valid_for_read and ammo[1].ammo or "empty"))
end

local function evaluate_probe()
  local extra = tree_names()
  check(listed(extra, "probe-tree"), "classifier accepted a scenery tree that drops wood")
  check(not listed(extra, "probe-tree-farm"), "classifier rejected a 'tree farm' that drops iron")
  check(not listed(extra, "probe-tree-chest"), "classifier rejected a container named tree that drops wood")

  local damaged, dead = count_hit(rig_p.trees)
  check(dead + damaged >= #rig_p.trees - 1,
    "scenery trees were burned (dead " .. dead .. ", damaged " .. damaged .. " of " .. #rig_p.trees .. ")")
  check(chests_intact(rig_p), "probe control chest took no damage")
  check(untouched(rig_p.farms), "the 'tree farm' building took no damage")
  check(untouched(rig_p.containers), "the tree-named container took no damage")
end

local function finish()
  if character and character.valid then
    character.shooting_state = { state = defines.shooting.not_shooting, position = aim_a }
  end

  check(prototypes.item["agrisprayer-mk-tree"] ~= nil, "gun item prototype exists")
  check(prototypes.item["agrisprayer-mk-tree-fuel-injector"] == nil, "the fuel injector is gone")
  check(prototypes.item["agrisprayer-mk-tree-biocide"] ~= nil, "Biocide prototype exists")
  check(prototypes.entity["agrisprayer-mk-tree-flame"] ~= nil, "cosmetic fire prototype exists")

  local gun_recipe = game.forces.player.recipes["agrisprayer-mk-tree"]
  check(gun_recipe ~= nil and gun_recipe.enabled, "gun recipe is available from the start")
  local biocide_recipe = game.forces.player.recipes["agrisprayer-mk-tree-biocide"]
  check(biocide_recipe ~= nil and biocide_recipe.enabled, "Biocide recipe is available from the start")

  local biocide = prototypes.item["agrisprayer-mk-tree-biocide"]
  local vanilla = prototypes.item["flamethrower-ammo"]
  if biocide and vanilla then
    check(biocide.magazine_size == vanilla.magazine_size * 100,
      "Biocide holds 100x a vanilla flamethrower canister (" .. tostring(biocide.magazine_size) .. " shots)")
  end

  if #failures > 0 then
    for _, line in ipairs(failures) do log("FAILURE: " .. line) end
    script.finish_test(false)
  else
    script.finish_test(true)
  end
end

script.on_event(defines.events.on_script_trigger_effect, function(event)
  if event.effect_id ~= "agrisprayer-mk-tree-burn" then return end
  events = events + 1
end)

local function fire_at(target)
  character.shooting_state = { state = defines.shooting.shooting_selected, position = target }
  if not fire_seen and surface.count_entities_filtered({ name = "agrisprayer-mk-tree-flame" }) > 0 then
    fire_seen = true
  end
  local alight = burning_count()
  if alight > max_burning then max_burning = alight end
end

script.on_event(defines.events.on_tick, function(event)
  local tick = event.tick

  if tick == 1 then
    if setup() then
      phase = "burst"
      shot_start, shot_stop = 2, 122
    else
      script.finish_test(false)
    end
    return
  end

  if phase == "burst" then
    if tick >= shot_start and tick <= shot_stop then
      fire_at(aim_a)
    elseif tick == 240 then
      evaluate_burst()
      aim_p = { x = aim_a.x, y = aim_a.y + 48 }
      clear_area(aim_p, 14)
      character.teleport({ x = aim_p.x + 6, y = aim_p.y })
      rig_p = build_probe_rig(aim_p)
      check(#rig_p.trees >= 5, "probe rig placed " .. #rig_p.trees .. " scenery trees")
      phase = "probe"
      shot_start, shot_stop = 242, 302
    end
    return
  end

  if phase == "probe" then
    if tick >= shot_start and tick <= shot_stop then
      fire_at(aim_p)
    elseif tick == 420 then
      evaluate_probe()
      finish()
      phase = "done"
    end
  end
end)

