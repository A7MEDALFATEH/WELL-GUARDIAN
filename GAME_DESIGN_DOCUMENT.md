# Game design document

## Audience and mission

Engineering students practice the sequence and trade-offs of a cased-hole completion. Exhibition visitors learn the same concepts through Oily's guided story. Both use the same state model and stage data. Exhibition mode advances automatically once a decision succeeds and its animation plays. Engineering mode leaves advancement to the player and exposes more parameters and technical descriptions.

The persistent well combines a layered 3D cutaway, mechanical equipment assemblies and flow particles. Oily guides the player. Aqua and Sandy identify the two main unwanted-production mechanisms. The player can inspect the completed well and replay the mission to compare results.

## Mission flow

| Stage | Objective | Consequence represented in the world |
| --- | --- | --- |
| 01. The mission begins | Enter the well and meet Oily | The camera travels from surface equipment into the geological section. |
| 02. Wellbore stability | Select structural support and zonal isolation | An unstable section sheds fragments, and earlier poor choices affect the integrity score. |
| 03. Casing and cement | Observe the construction sequence | Casing supports the bore. Cement circulates and forms the annular sheath. |
| 04. Selective perforation | Choose an interval within the suitable oil zone | Tunnels connect the reservoir with the casing. A selection below the contact gives direct water inflow in the preview. |
| 05. Water coning | Adjust the pressure drawdown | The contact responds over time. Excessive drawdown can lift water to the perforations and increase preview water cut. |
| 06. Sand control | Select the screen and gravel pack | Fluid continues through the filter. Sand entry is reduced, and the filter adds a pressure loss. |
| 07. Tubing and packer | Choose the intended flow conduit | The packer seals the annulus. Reservoir fluid uses the tubing path. |
| 08. Safety valve and tree | Verify hydraulic control and flow barriers | The player observes the SSSV flapper and learns the roles of the surface control equipment. |
| 09. First oil | Start controlled production after verifying the path | Oil reaches the surface line, and the production dashboard starts recording live estimates and cumulative oil. |
| 10. Emergency shutdown | Activate the simulated ESD | Surface valves close, control pressure is released, and the SSSV isolates reservoir-supplied surface production. |
| 11. Final evaluation | Review the resulting well and decisions | Results include rank, mistakes, retries, and achievements. The well remains available for inspection. |

The environment keeps equipment installed as the player advances. Incorrect decisions keep the stage open and change the scenario or game scores. Players can retry, use hints, or restart from the pause menu.

## Visual and interface systems

- Well cutaways frame the vertical completion path from the reservoir to the tree and production facility. Gold indicates oil, blue indicates water, and amber particles indicate formation solids.
- The stage camera uses eased transitions. Engineering Mode and completed-well inspection also allow user-controlled views. Reduced motion shortens or removes immersive movement.
- The dashboard distinguishes tutorial preview rates from surface production estimates. Integrity, safety and efficiency are game scores. Costs are illustrative.
- The encyclopedia presents isolated 3D models with movement, zoom and section controls. Each entry has beginner and engineering descriptions.
- The language setting changes interface text, text direction, subtitles, and the narration tracks while the game is running. Fonts and audio are bundled for offline use.

## Source layout

| Path | Responsibility |
| --- | --- |
| `scenes/main/` | Startup scene and project entry point |
| `scripts/core/` | Composition, screen navigation, language and preferences |
| `scripts/engineering/` | Persistent well, calculations, scoring, and domain events |
| `scripts/gameplay/` | Bilingual stage dialogue, prompts, options and technical context |
| `scripts/ui/` | Menu, mission dashboard, settings, equipment browser and catalog |
| `scripts/world/` | 3D geometry, cutaway, effects, inspection models and camera |
| `scripts/characters/`, `scripts/audio/` | Mascot animation, narration, music and cues |
| `resources/branding.cfg` | Editable exhibition identity |
| `tests/` | Engineering and game flow tests |
