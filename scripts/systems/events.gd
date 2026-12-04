extends Node
## Global signal bus. Systems talk through here so they stay decoupled
## (and so a future network layer can hook into one place).

signal gunshot(origin: Vector3, shooter: Node)
signal noise_made(origin: Vector3, radius: float, kind: StringName)
signal player_masked(player: Node)
signal alarm_raised(reason: String)
signal loot_collected(amount: int, label: String)
signal loot_secured(amount: int)
signal objective_changed(text: String, detail: String)
signal hint(text: String)
signal npc_state_changed(npc: Node, state_name: String)
signal npc_down(npc: Node)
signal mission_finished(success: bool)
signal item_flag(flag: StringName)
signal police_arrived
signal player_damaged(amount: float, from: Vector3)
signal player_died
signal bullet_hit_npc(npc: Node, headshot: bool, killed: bool)
