-- A private ammo category keeps Biocide out of every other weapon, and every
-- other weapon's ammo out of the Agrisprayer.

local util = require("lib.util")

local NAME = "agrisprayer-mk-tree"

if util.exists("ammo-category", NAME) then return end

data:extend({
  {
    type = "ammo-category",
    name = NAME,
    icon = "__base__/graphics/icons/ammo-category/flamethrower.png",
    subgroup = "ammo-category"
  }
})

