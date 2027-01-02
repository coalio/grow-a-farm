# Why the sweep harness stays separate

Original COA-31 `2931aa54`: the replay gave zero accepted sweep failures. The centered stop, unsafe turn and seeded obstruction produced 12, 6 and 1 failures respectively, as expected. The complete four JSON reports matched the retained inputs byte for byte. The route driver requires a fresh `dist/coa53-*.json` destination.

Corrected COA-41 `2cb28b51`: `tests/integration/graybox-route-sweeps/export.luau:11` rejected the different bytes before scoring. Exit 2 is an input failure, not a count of collisions. Preserve both scenes and the original negative controls. Recheck all six plots, both rails, the loaded front, the reverse to the junction, Willow settling and bypass/recovery on the revised geometry.
