# Engineering model

WELL GUARDIAN follows one completion design through construction, selective perforation, fluid and solids management, installation, first oil and emergency isolation. Engineering and Exhibition modes run the same `WellState` equations and decisions. Engineering mode exposes the model inputs and technical explanations.

The reservoir is simplified to oil over formation water with no gas cap. It represents an unstable wellbore and weak sandstone requiring the selected cased-hole completion. Other geology can support open-hole completions or different sand-control methods. The game uses engineering terminology with illustrative parameter values, a fixed reservoir pressure during each run and a single production conduit.

## Workspace and interface

- `scripts/engineering/well_state.gd` owns equipment flags, well conditions, rates, penalties and achievement IDs.
- `scripts/gameplay/stages.gd` owns bilingual stage content, camera and audio cues, accessible achievement labels and choice descriptions.
- The 11 interface stages are numbered 01–11. Code uses indices 0–10 and zero-based option indices. `choose(stage, option)` records a decision on the current stage. `begin_stage(index)` advances one stage only after a successful decision. Both return whether the operation succeeded.
- `stage_started(stage_index)` signals a stage transition or reset. `decision_made(stage_index, choice_index, success, error_code)` provides the result of each valid decision attempt. `achievement_unlocked(id)` is emitted once per achievement in a run.
- `tests/engineering_test.gd` covers the stage data and deterministic model behavior. Run it with `godot --headless --path . --script res://tests/engineering_test.gd`.

## Physical quantities and model inputs

| Quantity | Unit | Default or interpretation |
| --- | --- | --- |
| Reservoir pressure `Pr` | psi | 3,400. Adjustable from 1,800 to 4,500. |
| Drawdown `ΔP` | psi | 600 initially. Adjustable from 100 to 2,000, limited by `Pr`. |
| Flowing bottomhole pressure `Pwf` | psi | `Pr − ΔP`. |
| Permeability `k` | mD | 180. Adjustable from 60 to 420. Used as one effective inflow and coning parameter. |
| Effective distance to contact `d` | ft | Initially 35. The typical selected interval gives 35.1. Adjustable from 12 to 60. |
| Educational productivity index `J` | bbl/d/psi | `0.74 × k / 180`. |
| Oil, water and total liquid rate | bbl/d | Estimated separately in the controlled-test preview and surface production. |
| Water cut | % of liquid rate | Water rate divided by total liquid rate, expressed as a percentage. |
| SSSV control pressure | psi | Uses 0 or 3,000 in the scenario. |
| Simulated elapsed time | s internally | 120 simulated seconds per unpaused real second. The report converts to hours. |
| Cumulative surface oil | bbl | Numeric integral of the estimated live oil rate over simulated time. |
| Illustrative completion cost | kUSD | Scenario equipment and rework charges. |

The interval slider uses a normalized depth index increasing down the well, with a suitable window of 22–58 and oil–water contact at 70. A tested oil interval updates `d` to `clamp((70 − interval) × 1.17, 12, 60)` ft. Engineering mode can explore effective distance independently of the drawn contact.

## Inflow, water and sand

### Inflow estimate

The model uses a linear educational inflow relationship. The screen, pack and accumulated plugging reduce effective drawdown through the lumped pressure-loss term `L`.

```text
ΔP       = Pr − Pwf
q_inflow = J × max(ΔP − L, 0)
q_water  = q_inflow × water_fraction
q_oil    = q_inflow − q_water
q_liquid = q_oil + q_water
WC       = 100 × q_water / q_liquid if q_liquid > 0, otherwise 0
```

The perforation, water, sand, tubing and safety stages display controlled-test or design-preview estimates through `preview_oil_rate`, `preview_water_rate` and `preview_water_cut`. Tests in the formation have no surface-flow path. They leave live oil and water rates, and cumulative surface oil, at zero. After the first-oil decision the live surface stream supplies the reported `oil_rate`, `water_rate`, `total_rate` and `water_cut`. When the flow gate closes, that stream is zero. The model integrates `q_oil × simulated_step_seconds / 86400` each time step. [SLB Energy Glossary, drawdown](https://glossary.slb.com/en/terms/d/drawdown) · [inflow performance relationship](https://glossary.slb.com/en/terms/i/inflow_performance_relationship) · [water cut](https://glossary.slb.com/en/terms/w/water_cut)

### Water sources

Direct water production occurs immediately in the test when the selected interval is at or below contact index 70. Its preview inflow is entirely water. A completion attempt outside the suitable oil window but above the contact has no preview inflow. The player can retry either mistake.

With correctly placed perforations, excess drawdown raises the contact locally. The internal cone extent `C` approaches a target and reaches the producing interval at `C = 1`. The rendered fractional height is capped at 1. The model can continue increasing the extent beyond breakthrough, which raises the estimated water fraction.

```text
ΔP_ref = clamp(750 × (d / 35)^0.65 × (180 / k)^0.35, 350, 1450)
C_target = clamp(0.50 × (ΔP / ΔP_ref)^2, 0, 1.45)
C_next = C + (C_target − C) × (1 − exp(−real_step_seconds / τ))
water_fraction = clamp(1.72 × (C − 1), 0, 0.78) after coning
```

Rise and recession time constants are 1.25 and 2.4 real seconds. The scenario starts the coning challenge at a drawdown of at least 1,150 psi so visitors can see the progression. The reduce-drawdown decision caps drawdown at 80% of `ΔP_ref`, allowing the cone to recede gradually. The pressure scale, exponents and time constants are responsive teaching parameters. Coning prediction in a reservoir also depends on mobility ratios, horizontal and vertical permeability, geometry, well placement and operating history. [SLB Energy Glossary, water coning](https://glossary.slb.com/en/terms/w/water_coning)

### Sand transport and pack pressure loss

The instability challenge begins with falling wall fragments. A later challenge represents formation grains liberated near the producing interval. The illustrative slider range for pack condition `g` is 0.35 to 1.0. The teaching risk combines drawdown and capture performance. Once the pack is installed, both fluids still pass through the screen and gravel. The model only applies its solids retention factor to grain transport.

```text
retention = 0.87 × g with screen and gravel, otherwise 0
sand risk = clamp(95 × ΔP / 1450 × (1 − retention), 0, 100)
plugging target = sand risk / 100
L = 150 × plugging + pack loss
pack loss = 45 + 220 × (1 − g) with screen and gravel, otherwise 0
```

Plugging approaches its target with a 3.2 real-second time constant. Sand risk is an illustrative index. Sand model coefficients and pressure losses are selected to show the trade-off between inflow, solids control and degraded pack condition. Actual gravel-pack design considers grain-size distribution, carrier-fluid placement, screen sizing and retained permeability. [SLB Energy Glossary, gravel pack](https://glossary.slb.com/en/terms/g/gravel_pack)

## Completion and isolation

| Component | Role in this scenario |
| --- | --- |
| Casing and cement | Structural support and zonal isolation. The animation depicts slurry descending inside the casing and returning through the annulus. |
| Perforations | Connections through casing and cement into the selected reservoir interval. |
| Screen and gravel pack | Retain formation grains while reservoir fluids reach the completion flow path. |
| Tubing and packer | Tubing conveys produced fluids. The packer seals and anchors the tubing-to-casing annulus above the producing interval. |
| Surface-controlled SSSV | Hydraulic control pressure holds the flapper open. Releasing it closes the flapper. The educational opening threshold is 1,550 psi. |
| Wellhead, Christmas tree and choke | Support and pressure containment, separate surface isolation valves and a flow-restriction device. The choke has an illustrated flow-path role. Drawdown is the numerical control for inflow. |
| ESD | Commands both surface isolation valves closed and releases SSSV control pressure. The secured state latches until restart. |

Surface flow requires a suitable perforation, all design equipment, a sealed annulus, verified barriers, an open SSSV, open master and wing valves and an active production command. Loss of modeled hydraulic pressure or closure of either surface valve prevents reservoir-supplied flow immediately. Trapped fluid above a closed barrier can remain in the scene. Actual shutdown sequencing, leak testing and operating procedures depend on the facility and approved well design. [SLB Energy Glossary, casing](https://glossary.slb.com/en/terms/c/casing) · [cementing](https://glossary.slb.com/en/terms/c/cementing) · [perforation](https://glossary.slb.com/en/terms/p/perforation) · [packer](https://glossary.slb.com/en/terms/p/packer) · [production tubing](https://glossary.slb.com/en/terms/p/production_tubing) · [wellhead](https://glossary.slb.com/en/terms/w/wellhead) · [Christmas tree](https://glossary.slb.com/en/terms/c/christmas_tree)

Examples of engineering requirements for U.S. offshore dry-tree installations are available in the electronic Code of Federal Regulations. [30 CFR § 250.812, surface-controlled SSSVs](https://www.law.cornell.edu/cfr/text/30/250.812) · [30 CFR § 250.855, emergency shutdown system](https://www.law.cornell.edu/cfr/text/30/250.855)

## Game scoring and costs

Integrity, efficiency and safety are points on a 0–100 game scale. Integrity starts at 35 and gains 27 for casing, 13 for cement, 5 for tubing, 15 for a sealed annulus and 5 for gravel. Errors in instability, sand management or flow path selection can deduct integrity points. Safety starts at 50, gains 10 for a sealed annulus, 20 for verified safety barriers and 20 for securing the well. An active emergency temporarily deducts 20. An incorrect barrier decision deducts 7 and each unsafe emergency choice deducts 13 for the run.

Efficiency combines useful oil rate, liquid quality and sand control during design and verified first production. While oil inflow is positive it is

```text
rate_score = clamp(q_oil / (J × 570), 0, 1)
efficiency = clamp(100 × (0.65 × rate_score + 0.35 × (1 − water_fraction))
                   − 0.28 × sand_risk, 0, 100)
```

With zero oil inflow it is zero. The last first-production efficiency is preserved for evaluation once the alarm starts, so extra oil during the emergency never improves that score. The live rate indicators continue reflecting the physical gate and the actual modeled flow.

The baseline equipment total is 730 kUSD. The model adds illustrative rework costs of 6 kUSD for an unsuitable interval, 18 kUSD for testing an interval in the water zone, and 12 kUSD for attempting premature perforation in the instability decision. Comparing plans shows how avoidable rework increases cost, and adjusting drawdown or pack condition shows the performance trade-off at the same equipment cost.

```text
cost_score = clamp(100 − 100 × (cost_kUSD − 730) / 250, 0, 100)
total = 0.45 × safety + 0.35 × integrity + 0.15 × efficiency + 0.05 × cost_score
```

Final ranking requires an installed completion, verified barriers and secured isolation. Well Guardian requires safety and integrity of at least 90 each, a weighted total of at least 88 and at most two mistakes. Senior Completion Engineer requires safety of at least 74, integrity of at least 76 and total points of at least 74. Well Completion Engineer requires safety of at least 55 and integrity of at least 65. Other results receive Completion Trainee. Achievement unlocks track the completion milestones.

The model is an educational approximation with fixed reservoir pressure, simplified valve behavior and no multiphase hydraulics, CFD, geomechanical or flow-assurance calculation. Use validated engineering models, physical data and approved procedures for actual well design, production forecasts and emergency operation.
