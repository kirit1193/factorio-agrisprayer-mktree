-- Test-only prototypes used by tools/dev-test.ps1. Never shipped: `tests/` is
-- not listed in .modfiles.
--
-- probe-tree      - scenery that is NOT type "tree", has "tree" in its name and
--                   order, and drops wood. The classifier must accept it.
-- probe-tree-farm - scenery that has "tree" in its name but drops iron plates.
--                   The classifier must reject it, so it survives the test.
-- probe-tree-chest - a CONTAINER named "tree" that drops wood. Name and drops
--                   both qualify; only the prototype type saves it. This is the
--                   case that proves the type gate holds.

local icon = { filename = "__base__/graphics/icons/wood.png", width = 120, height = 64 }

data:extend({
  {
    type = "simple-entity",
    name = "probe-tree",
    flags = { "placeable-neutral", "placeable-off-grid", "breaths-air" },
    icon = "__base__/graphics/icons/wood.png",
    picture = icon,
    collision_box = { { -0.2, -0.2 }, { 0.2, 0.2 } },
    selection_box = { { -0.5, -0.5 }, { 0.5, 0.5 } },
    max_health = 50,
    minable = { mining_time = 0.5, result = "wood", count = 1 },
    order = "z[probe-tree]"
  },
  {
    type = "simple-entity",
    name = "probe-tree-farm",
    flags = { "placeable-neutral", "player-creation" },
    icon = "__base__/graphics/icons/wood.png",
    picture = icon,
    collision_box = { { -0.4, -0.4 }, { 0.4, 0.4 } },
    selection_box = { { -0.5, -0.5 }, { 0.5, 0.5 } },
    max_health = 50,
    minable = { mining_time = 0.5, result = "iron-plate", count = 1 },
    order = "z[probe-tree-farm]"
  },
  {
    type = "container",
    name = "probe-tree-chest",
    flags = { "placeable-neutral", "player-creation" },
    icon = "__base__/graphics/icons/wood.png",
    picture = icon,
    inventory_size = 1,
    collision_box = { { -0.4, -0.4 }, { 0.4, 0.4 } },
    selection_box = { { -0.5, -0.5 }, { 0.5, 0.5 } },
    max_health = 50,
    minable = { mining_time = 0.5, result = "wood", count = 4 },
    order = "z[probe-tree-chest]"
  }
})
