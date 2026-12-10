# Visual parity

Use [Code](../../code/SKILL.md) for the change. Before editing, capture the reference and the states the user wants matched. Use the same viewport, scale, fonts, data and animation state for the resulting screenshots.

Give the writer the reference, the target and the acceptance criterion. Compare the two captures on the actual rendering surface. For a pixel-exact request verify a zero diff. If the environment produces variation, measure it by capturing the unchanged reference twice. Report any remaining difference with its location. Keep the reference and comparison settings fixed throughout the change.
