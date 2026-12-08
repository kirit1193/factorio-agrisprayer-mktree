# Agrisprayer Mk Tree

**Your factory has a tree problem.**

Every good factory starts the same way: you pick a spot, you lay the first belt,
and then you notice the forest. Two hundred trees, right where the main bus has
to go. So you chop. And chop. And the submachine gun you are using as a chainsaw
does nothing but waste bullets.

The **Agrisprayer Mk Tree** is the answer. A handheld biocide sprayer built for
exactly one job: making the forest stop being in the way.

## Burn it down

Point it at a forest and hold fire. A jet of biocide roars out to **35 tiles**,
more than twice the reach of the stock flamethrower, at three times its rate.
Trees catch, burn in **green flame**, and fall over a fraction of a second later.
Sweep the beam and the whole treeline goes with it.

## Ammo you can actually afford

**Biocide** is the only ammo, and it is built from the stuff you are already
standing in: **ten wood and ten stone make 100 canisters**. Each canister holds
**10 000 shots** - exactly a hundred times a flamethrower canister - so one craft
batch is a million shots of forestry. A full stack will outlive your save.

Crafting:

* Agrisprayer Mk Tree: **50 iron plates**
* Biocide: **10 wood + 10 stone -> 100 canisters**

No technology, no oil, no military science. Available in the first minute.

## It cannot hurt anything else

This is the part that matters, and it is not a balance promise - it is how the
mod is built.

* The flame stream deals **zero damage**. It exists to look right.
* The fire that burns on the trees deals **zero damage**. It exists to look right.
* Only an explicit query for tree prototypes is ever damaged, re-checked per
  entity before every hit.
* That includes trees other mods implemented as scenery: they are matched on
  name, order, group, subgroup and what they drop when mined.

Biters, worms, nests, your factory, your belts, your chests, cliffs, your own
character: untouched. Fire it into a biter nest and watch the forest behind it
burn while the biters keep chewing.

## No pollution

The green fire emits nothing. Not a puff. Your tree-clearing spree leaves no
pollution cloud, attracts no biters, and does not speed up evolution.

## The numbers

| | Stock flamethrower | Agrisprayer Mk Tree |
|---|---|---|
| Range | 15 | **35** |
| Cooldown | 1 | **0.3** |
| Shots per canister | 100 | **10 000** |
| Can it hit biters | yes | **never** |
| Pollution | some | **none** |

## Compatibility

Additive only. Every prototype is new-named, nothing vanilla is modified, and
every vanilla lookup is guarded, so a total conversion that removes the
flamethrower chain makes this mod quietly do nothing instead of breaking your
save. Loads cleanly next to a 38-mod Py + Space Age + HD stack.

Space Age is optional. Gleba's plants are a separate prototype type and are left
alone unless you flip the "Also burn plants" setting.

## FAQ

**Does it work on modded trees?**
Yes. Trees are matched by prototype type first, and scenery-type trees that drop
wood are caught by the classifier.

**Does it need Space Age?**
No.

**Can I add it to an existing save?**
Yes. It only adds prototypes.

**Will it clear cliffs or rocks?**
No. Trees only. Rocks are not trees, and the mod will not pretend otherwise.

**Why green fire?**
Because it is biocide, not napalm.
