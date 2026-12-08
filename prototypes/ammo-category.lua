-- A private ammo category keeps the fuel injector out of every other weapon in
-- the game, and every other weapon's ammo out of the Mk Tree.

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
