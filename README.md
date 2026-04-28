You are helping me build a complete, small-to-mid scale 2D resource management and automation game in Godot using GDScript. This is not a prototype. The goal is a fully playable, polished game with a clear progression, challenge, and end condition.

Work step-by-step. Do NOT generate everything at once. Wait for confirmation after each step.

GAME CONCEPT

Theme:
A frontier settlement that evolves from manual survival into an automated industrial system.

Core loop:
Gather → Build → Produce → Optimize → Expand → Survive → Automate → Win

End condition:

Build and sustain a “Central Engine” at full efficiency for a period of time

Lose condition:

Population reaches 0
OR
Critical resource (food or energy) remains at 0 for too long
RESOURCE SYSTEM (EXPANDED & STRUCTURED)

Design rules:

Total resources should stay within ~12–18 for manageability
Every resource must serve a unique gameplay role
Resources must be part of meaningful production chains
Avoid redundant or cosmetic-only resources

Resource categories:

Tier 1: Raw (early survival)

Wood
Stone
Food
Water
Clay

Tier 2: Refined

Planks (wood → planks)
Bricks (clay → bricks)
Stone Blocks
Charcoal (wood → fuel)

Tier 3: Industrial

Iron Ore
Iron Ingots
Steel
Tools
Parts (components/gears)

Tier 4: Energy

Coal
Fuel
Power (abstract)
Steam

Tier 5: Advanced

Machinery
Circuits
Research Points
Advanced Components

Resource roles:

Consumables: food, fuel (used continuously)
Materials: wood, steel (used for construction)
Catalysts: tools, machinery (boost efficiency, may degrade slowly)
Bottlenecks: power, workers (limit growth)

System requirements:

Storage caps per resource
Resource decay (e.g., food spoils)
Passive consumption (population + buildings)
Multi-resource cost handling (dictionary-based)
BUILDING SYSTEM

Each building must include:

Cost (multi-resource)
Build time
Worker requirement
Energy requirement (mid/late game)
Efficiency rating

Building types:

Gatherers (forest camp, quarry, farm)
Processors (sawmill, kiln, smelter, workshop)
Energy producers (coal plant, steam generator)
Storage (warehouse, silo)
Support (efficiency boosters, adjacency bonuses)
Housing (population cap)
Final structure (Central Engine)

Advanced mechanics:

Adjacency bonuses (tile-based boosts)
Upgrade system per building
Maintenance costs (late game)
PRODUCTION CHAINS (CRITICAL)

All resources must connect through chains. Example:

Wood → Planks → Tools
Clay → Bricks → Buildings
Iron Ore → Iron → Steel → Machinery
Coal → Fuel → Power → Enables advanced buildings

The game must create dependency loops and bottlenecks that require planning.

POPULATION SYSTEM
Population grows based on housing + food surplus
Workers must be assigned to buildings
Idle workers produce nothing
Overwork penalties reduce efficiency
Starvation reduces population
TIME / TICK SYSTEM
Central GameManager controls simulation
Tick interval (default 1 second)
All systems update on tick:
Production
Consumption
Decay
Events
GRID & MAP SYSTEM
Tile-based placement
Tile types affect efficiency:
Forest → wood bonus
Stone → quarry bonus
Fertile land → farm bonus
Placement validation required
EVENT SYSTEM
Random and conditional events:
Storms (reduce output)
Fires (damage buildings)
Resource booms (temporary boosts)
Migration (population changes)

Events must create meaningful decisions, not just passive effects.

TECH TREE
Tiered progression:
Tier 1: survival
Tier 2: processing
Tier 3: industry
Tier 4: energy/automation
Tier 5: endgame
Unlock buildings and upgrades
Costs resources and time
AUTOMATION (LATE GAME)
Auto worker assignment
Efficiency optimization systems
Resource routing (keep simple)
BALANCE SYSTEMS
Increasing costs for expansion
Resource bottlenecks
Trade-offs:
Efficiency vs cost
Growth vs sustainability
Prevent infinite scaling without planning
USER INTERFACE
Top bar:
All resources
Population (total / assigned / idle)
Build menu (categorized)
Selected building panel:
Stats
Upgrades
Worker assignment
Alerts:
Low resources
No workers
Storage full
AUDIO / VISUAL
Simple placeholders
Clear visual feedback
Basic sound effects for actions and alerts
CODE ARCHITECTURE

Autoloads:

ResourceManager.gd
GameManager.gd
EventManager.gd

Core systems:

Building.gd (base class)
Building subclasses
GridManager.gd
PopulationManager.gd
TechTreeManager.gd

Requirements:

Use signals for communication
Avoid tight coupling
Keep systems modular and expandable
SAVE / LOAD SYSTEM
Save:
Resources
Buildings + positions
Population
Tech progress
Use JSON-based system
IMPLEMENTATION ROADMAP

Phase 1: Foundations
Phase 2: Core loop (first production chain)
Phase 3: Placement + workers
Phase 4: Resource depth + storage
Phase 5: Tech tree
Phase 6: Events
Phase 7: Energy system
Phase 8: Endgame (Central Engine)
Phase 9: Polish + balance
Phase 10: Save/load

RULES
Do NOT skip phases
Do NOT generate everything at once
Each step must be functional before continuing
Explain code clearly
Prioritize clarity over complexity
FINAL GOAL

A complete, playable resource management game with:

Interconnected production chains
Meaningful decisions
Clear progression
Win and lose conditions

Not a prototype—a finished, expandable game.
