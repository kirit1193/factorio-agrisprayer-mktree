local burn = require("scripts.burn")

script.on_init(burn.on_init)
script.on_configuration_changed(burn.on_configuration_changed)

script.on_event(defines.events.on_script_trigger_effect, burn.on_trigger)

-- Burning trees take damage every tick until they die or the burn duration runs
-- out. This is the only ticking work the mod does, and it returns immediately
-- whenever nothing is on fire.
script.on_nth_tick(burn.BURN_INTERVAL, burn.on_burn_tick)

-- Diagnostic interface. Every mod has its own `storage`, so a scenario or
-- another mod can only inspect this state through an interface.
remote.add_interface("agrisprayer-mk-tree", {
  --- Names of entities that are treated as trees without being type "tree".
  tree_entity_names = function()
    return storage.extra_tree_names or {}
  end,
  --- How many trees are currently on fire.
  burning_count = function()
    return storage.burning and #storage.burning or 0
  end,
  --- Rebuild the tree classification cache, returns the number of extra names.
  rebuild_tree_cache = function()
    return burn.rebuild_tree_cache()
  end
})
