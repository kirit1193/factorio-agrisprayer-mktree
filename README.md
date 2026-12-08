# Agrisprayer Mk Tree

Factorio 2.1 mod. A handheld sprayer that kills trees and nothing else.

## Contents

| Prototype | Type | |
|---|---|---|
| `agrisprayer-mk-tree` | gun | range 35, cooldown 0.3 |
| `agrisprayer-mk-tree-biocide` | ammo | 10 000 shots |
| `agrisprayer-mk-tree-stream` | stream | visual only |
| `agrisprayer-mk-tree-flame` | fire | visual only, green |
| `agrisprayer-mk-tree` | ammo category | private |

Recipes: gun 50 iron plates. Biocide 10 wood + 10 stone for 100 canisters.

## Damage

Trees within 2.5 tiles of a flame landing catch fire. A burning tree takes the
vanilla tree-fire damage per hit one and a half to two and a half times per tick,
fixed per tree when it catches, for up to 5 seconds.

Only trees are damaged. The stream and the fire entity carry no damage effects;
`scripts/burn.lua` applies every point of damage itself, after checking each
entity against a cached list of tree prototypes. Trees are matched by type
`tree`, plus scenery prototypes whose name, order, group or subgroup mentions
tree or stump and whose mining products include wood.

The per-hit damage is read from `fire-flame-on-tree` at load time and passed to
the runtime stage as mod data, so a rebalance of vanilla fire carries over.

## Pollution

None. The fire clone has no emissions.

## Compatibility

Additive only. No vanilla prototype is modified. All vanilla lookups are guarded,
so a pack without the flamethrower chain loads with the mod inert instead of
erroring.

Space Age is optional. Gleba plants use the `plant` type and are ignored unless
the "Also burn plants" setting is on.

## Build and test

```
./tools/package.ps1
./tools/dev-test.ps1
```

`dev-test.ps1` needs Factorio installed. It copies the mod and `tests/probe-tree`
into a temporary mod directory and runs `--create` plus the `agrisprayer-test`
scenario.

## Upload

```
$env:FACTORIO_API_KEY = "..."
./tools/publish.ps1
```

## License

MIT.
