-- The gun. Mechanics are set explicitly so a modded flamethrower cannot leak
-- a different attack type or ammo category into it.
local util = require("lib.util")

if not util.exists("stream", "agrisprayer-mk-tree-stream") then return end
if not util.exists("ammo-category", "agrisprayer-mk-tree") then return end

local FALLBACK = {
  type = "gun",
  name = "agrisprayer-mk-tree",
  icon = "__base__/graphics/icons/flamethrower.png",
  subgroup = "gun",
  order = "e[flamethrower]-b[mk-tree]",
  stack_size = 5,
  attack_parameters = {
    type = "stream",
    cooldown = 0.3,
    range = 35,
    min_range = 1.5,
    movement_slow_down_factor = 0.4,
    gun_barrel_length = 0.8,
    gun_center_shift = { 0, -1 }
  }
}

local gun = util.clone("gun", "flamethrower") or FALLBACK

gun.name = "agrisprayer-mk-tree"
gun.order = "e[flamethrower]-b[mk-tree]"
gun.stack_size = gun.stack_size or 5
gun.icon = "__agrisprayer-mk-tree__/graphics/agrisprayer.png"
gun.icon_size = 64
gun.icons = nil
-- No self-recycling recipe: an overhaul's data-updates (PyPostProcessing does
-- this) otherwise logs a warning about deleting it, and recycling a utility
-- tool buys nothing.
gun.auto_recycle = false
util.unhide(gun)

gun.attack_parameters = gun.attack_parameters or {}
local attack = gun.attack_parameters

attack.type = "stream"
attack.cooldown = 0.3
attack.range = 35
attack.min_range = 1.5
attack.movement_slow_down_factor = 0.4

-- Exactly one ammo category, ours. ammo_categories and ammo_type are the
-- alternatives a mod may have set on the source prototype; either would sit
-- next to ammo_category and is at best ambiguous, at worst a load error.
attack.ammo_category = "agrisprayer-mk-tree"
attack.ammo_categories = nil
attack.ammo_type = nil
attack.fluids = nil

-- Pitch the firing loop up so it reads as a sprayer rather than a flamethrower
-- roar. Sound.speed is playback rate, which takes the pitch with it.
local SOUND_PITCH = 1.5
local SOUND_PITCH_SPREAD = 0.06

local function set_pitch(node)
  if type(node) ~= "table" then return end
  if node.filename then
    node.min_speed = SOUND_PITCH - SOUND_PITCH_SPREAD
    node.max_speed = SOUND_PITCH + SOUND_PITCH_SPREAD
    if node.volume then node.volume = node.volume * 0.8 end
  end
  for _, child in pairs(node) do
    if type(child) == "table" then set_pitch(child) end
  end
end

set_pitch(attack.cyclic_sound)

data:extend({ gun })

