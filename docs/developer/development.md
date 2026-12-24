# Development

## Testing in game

The repo root is the addon folder. Link it into the client's AddOns folder so edits show up
after a `/reload`:

```
mklink /J "E:\Program Files (x86)\World of Warcraft\_classic_beta_\Interface\AddOns\carbs-improved-tooltips" "D:\workspace\carbs-improved-tooltips"
```

## How the tooltip rewrite works

`carbs-improved-tooltips.lua` registers a `TooltipDataProcessor.AddTooltipPreCall` for `Item` and
`Spell` tooltips and runs each left-hand line through `getReplacementText` before the tooltip is
drawn. `Spell` covers profession recipes, which list the item they make.

- Every rewrite is one entry in the `rules` table: an anchored `pattern` and a `format`
  function that receives the pattern's captures and returns the new text.
- Rules are tried in order and the first match wins. Each line runs one `text:match` per rule,
  and its captures go straight into `format`, so nothing is matched twice.
- `getReplacementText` passes three captures to `format`, so a pattern may have at most three.
  Raise that if a future rule needs more. A `format` may return `nil` to leave the line alone.
- Spell damage and healing patterns end in `(.*)$` to capture what follows the amount (or
  "effects"). `conditionSuffix` turns ". This effect is doubled at Night." into ", doubled at
  Night" and " while in X areas." into " while in X areas" on each stat line, and returns `nil`
  for any other ending so that line is left unchanged.
- Movement speed keeps whatever follows the percentage (e.g. " in Snowy areas") as is.
- Every pattern starts with `^Equip: `, so a line that isn't an Equip line fails each pattern
  within its first few characters. Anchoring also leaves lines that only look similar alone.
- A line that becomes two stats (damage and healing) returns both joined with `\n`.
- To add a rewrite, add a rule and a row to the README table.
- Lines whose text is a secret value (`issecretvalue`) are skipped. Blizzard UI such as the
  Cooldown Manager calls `SetSpellByID` with secret text, and indexing it from addon code
  raises "attempt to index local 'text' (a secret string value ...)".
- Only lines a rule matches are written back. Any field addon code assigns is tainted, and when
  Blizzard's tooltip code reads it, its execution is tainted too and then fails on the secret
  values in the same tooltip (e.g. "attempt to index local 'color' (a secret table value ...)").

The client is interface 16001: a Retail-style API with classic-era item text.
