-- Biocide ammo. 10 000 shots per canister.
local util = require("lib.util")

if not util.exists("stream", "agrisprayer-mk-tree-stream") then return end
if not util.exists("ammo-category", "agrisprayer-mk-tree") then return end
if util.exists("ammo", "agrisprayer-mk-tree-biocide") then return end

data:extend({
  {
    type = "ammo",
    name = "agrisprayer-mk-tree-biocide",
    icon = "__agrisprayer-mk-tree__/graphics/biocide.png",
    icon_size = 64,
    auto_recycle = false,
    ammo_category = "agrisprayer-mk-tree",
    magazine_size = 10000,
    stack_size = 100,
    subgroup = "ammo",
    order = "e[flamethrower]-c[biocide]",
    ammo_type = {
      target_type = "position",
      clamp_position = true,
      action = {
        type = "direct",
        action_delivery = {
          type = "stream",
          stream = "agrisprayer-mk-tree-stream"
        }
      }
    }
  }
})

