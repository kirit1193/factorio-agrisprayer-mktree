-- Green cosmetic fire, cloned from fire-flame-on-tree. Also publishes that
-- prototype's damage_per_tick to control.lua as mod data.
local util = require("lib.util")

if util.exists("fire", "agrisprayer-mk-tree-flame") then return end

local base = util.clone("fire", "fire-flame-on-tree") or util.clone("fire", "fire-flame")
if not base then
  log("[agrisprayer-mk-tree] no vanilla fire to clone, burning trees will not glow")
  return
end

-- Multiply tint. Red is pushed down hard so the orange body turns green; green
-- is untouched so the hot core stays bright; blue is kept just high enough that
-- the dying embers go dark green instead of muddy brown.
local GREEN_FIRE = { r = 0.22, g = 1.00, b = 0.30, a = 1.00 }

local flame = base
flame.name = "agrisprayer-mk-tree-flame"

-- Read the native tree-fire numbers before they are zeroed below. The burn in
-- control.lua applies exactly this damage per hit, so the mod stays consistent
-- with whatever the vanilla prototype (or a modpack's rebalance of it) does.
local native_damage = 35 / 60
if flame.damage_per_tick and flame.damage_per_tick.amount then
  native_damage = flame.damage_per_tick.amount
end

util.tint_sprites(flame.pictures, GREEN_FIRE)
util.tint_sprites(flame.secondary_pictures, GREEN_FIRE)
util.tint_sprites(flame.small_tree_fire_pictures, GREEN_FIRE)

-- damage_per_tick, spread_delay and maximum_spread_count are mandatory on fire
-- prototypes even though the API marks them optional. Zero damage and zero
-- spread: this fire can never hurt or spread to anything, trees included.
flame.damage_per_tick = { amount = 0, type = "fire" }
flame.tree_dying_factor = 0
flame.spread_delay = 3600
flame.spread_delay_deviation = 0
flame.maximum_spread_count = 0
flame.spawn_entity = nil
flame.on_damage_tick_effect = nil
flame.on_fuel_added_action = nil
flame.emissions_per_second = nil

-- the ground glow is green, not orange
if flame.light then
  flame.light.color = { r = 0.30, g = 1.00, b = 0.42, a = 0.85 }
end

-- Burn bright and fade quickly instead of smouldering for a minute.
flame.initial_flame_count = 0
flame.initial_lifetime = 120
flame.maximum_lifetime = 180
flame.fade_in_duration = 5
flame.fade_out_duration = 30
flame.smoke_fade_in_duration = 5
flame.smoke_fade_out_duration = 40

data:extend({ flame })

-- Hand the native fire's damage to the runtime stage. Mod data is the only
-- supported channel for that; control.lua reads it once and caches it.
data:extend({
  {
    type = "mod-data",
    name = "agrisprayer-mk-tree",
    data_type = "agrisprayer-mk-tree.native-fire",
    data = {
      tree_fire_damage = native_damage
    }
  }
})



