-- Recipes. Starter materials only, no technology gate.
local util = require("lib.util")

if util.exists("gun", "agrisprayer-mk-tree") and not util.exists("recipe", "agrisprayer-mk-tree") then
  data:extend({
    {
      type = "recipe",
      name = "agrisprayer-mk-tree",
      enabled = true,
      energy_required = 2,
      ingredients = {
        { type = "item", name = "iron-plate", amount = 50 }
      },
      results = {
        { type = "item", name = "agrisprayer-mk-tree", amount = 1 }
      }
    }
  })
end

if util.exists("ammo", "agrisprayer-mk-tree-biocide") and not util.exists("recipe", "agrisprayer-mk-tree-biocide") then
  data:extend({
    {
      type = "recipe",
      name = "agrisprayer-mk-tree-biocide",
      enabled = true,
      energy_required = 2,
      ingredients = {
        { type = "item", name = "wood", amount = 10 },
        { type = "item", name = "stone", amount = 10 }
      },
      results = {
        { type = "item", name = "agrisprayer-mk-tree-biocide", amount = 100 }
      }
    }
  })
end


