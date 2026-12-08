-- Flame stream clone. Deals no damage: its action reports where a particle
-- landed so control.lua can ignite trees there.
local util = require("lib.util")

local NAME = "agrisprayer-mk-tree-stream"

-- same multiply tint as the burning-tree fire, so the jet and the flames it
-- leaves behind are the same colour
local GREEN_FIRE = { r = 0.22, g = 1.00, b = 0.30, a = 1.00 }
local GREEN_JET = { r = 0.26, g = 1.00, b = 0.38, a = 1.00 }

local base = util.clone("stream", "handheld-flamethrower-fire-stream")
  or util.clone("stream", "flamethrower-fire-stream")

if not base then
  log("[agrisprayer-mk-tree] no vanilla flame stream to clone, the mod will stay out of the way")
  return
end

local stream = base
stream.name = NAME

-- Denser and faster than vanilla (interval 2 -> 1) so the cooldown 0.3 fire
-- rate actually reads on screen. `particle_horizontal_speed` sets how quickly
-- the flame reaches the far end of the 35 tile range.
stream.particle_buffer_size = 90
stream.particle_spawn_interval = 1
stream.particle_spawn_timeout = 1
stream.particle_horizontal_speed = 0.5
stream.particle_horizontal_speed_deviation = 0.05
stream.particle_vertical_acceleration = 0.005 * 0.6

-- retint the visible jet; the sprite alpha the vanilla values carry is kept
if stream.spine_animation then
  local spine = stream.spine_animation
  util.tint_sprites(spine, { r = GREEN_JET.r, g = GREEN_JET.g, b = GREEN_JET.b, a = 0.24 })
end
if stream.particle then
  local particle = stream.particle
  util.tint_sprites(particle, { r = GREEN_JET.r, g = GREEN_JET.g, b = GREEN_JET.b, a = 0.58 })
end

stream.action = {
  {
    type = "direct",
    action_delivery = {
      type = "instant",
      target_effects = {
        {
          type = "script",
          effect_id = "agrisprayer-mk-tree-burn"
        }
      }
    }
  }
}

data:extend({ stream })

