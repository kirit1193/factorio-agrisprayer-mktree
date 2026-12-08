-- data.raw helpers. Lookups tolerate missing prototypes.
local util = {}

--- data.raw lookup that never errors on a missing prototype type or name.
function util.raw(prototype_type, name)
  local group = data.raw[prototype_type]
  if not group then return nil end
  return group[name]
end

--- True if a prototype of this type and name exists right now.
function util.exists(prototype_type, name)
  return util.raw(prototype_type, name) ~= nil
end

--- Copy a prototype, or nil if it is gone.
function util.clone(prototype_type, name)
  local prototype = util.raw(prototype_type, name)
  if not prototype then return nil end
  return table.deepcopy(prototype)
end

--- Remove the "hidden" flag so a clone of a hidden vanilla prototype is
--- actually visible and craftable.
function util.unhide(item)
  item.hidden = nil
  if type(item.flags) == "table" then
    local flags = {}
    for i = 1, #item.flags do
      if item.flags[i] ~= "hidden" then
        flags[#flags + 1] = item.flags[i]
      end
    end
    item.flags = flags
  end
  return item
end

--- Walk an Animation/AnimationVariations tree and multiply-tint every sprite in
--- it. Animations are either flat sprites (filename/filenames/stripes) or layer
--- lists, and graphics mods produce both, so walk the whole structure instead
--- of assuming a shape.
function util.tint_sprites(root, color)
  local stack = { root }
  while #stack > 0 do
    local node = stack[#stack]
    stack[#stack] = nil
    if type(node) == "table" then
      if node.filename or node.filenames or node.stripes then
        node.tint = color
        node.tint_as_overlay = false
      end
      for _, child in pairs(node) do
        if type(child) == "table" then
          stack[#stack + 1] = child
        end
      end
    end
  end
end

return util

