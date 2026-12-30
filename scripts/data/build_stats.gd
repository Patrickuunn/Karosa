class_name BuildStats
extends RefCounted

var total_mass := 0.0
var com := Vector3.ZERO
var height := 0.0
var hype := 0
var integrity := 0
## Lean angle at which the float would tip. Lower means less stable.
var tip_angle_deg := 90.0
var over_clearance := false
var active_synergies: Array[StringName] = []
