extends SceneTree

func _initialize() -> void:
	var path := "res://docs/runtime_movesets.md"
	var original := FileAccess.get_file_as_string(path)
	var marker := "## The Last Oath — ISSHIN.md timelines"
	if marker in original: original = original.split(marker)[0].strip_edges()+"\n"
	original = original.replace("All 85 definitions","All 91 definitions")
	var lines := PackedStringArray()
	for line in original.split("\n"):
		if not line.begins_with("| `oath_"): lines.append(line)
	var text := "\n".join(lines)
	text += "\n\n"+marker+"\n\nThe Last Oath uses absolute contact clocks; other bosses retain the sequential minimum-startup recipes above. Times below are original authored values, not measurements of Sekiro footage. Each melee contact uses Fighter's single-hit route. S is restricted to pre-final hearts; P/L is restricted to the final heart.\n\n"
	text += "| Runtime ID | Tier | Category | Contact / spawn times from sequence start | Duration | Cooldown |\n| --- | --- | --- | --- | --- | --- |\n"
	for id in OathMoveData.definitions():
		var data: Dictionary = BossMoveCatalog.MOVES[id]
		var events := PackedStringArray()
		for step in data.steps:
			if step.has("attack"): events.append("%s %.2fs (%s)"%[step.attack,step.impact,step.weapon])
			elif step.effect == "projectiles":
				for shot in range(int(step.count)): events.append("shot %d %.2fs"%[shot+1,float(step.impact)+shot*float(step.get("interval",.25))])
			else: events.append("%s %.2fs"%[step.effect,step.impact])
		text += "| `%s` | %s | %s | %s | %.2fs | %.1fs |\n"%[id,"S" if data.phase==1 else "P/L",data.category,"; ".join(events),data.duration,data.cooldown]
	text += "\nCharged Silent Draw chooses once at 1.60s: range <=1.8m replaces both far cuts with a 1.95s hilt strike and 2.60s low sweep, ending 3.25s; otherwise the 2.80/3.14s crossing cuts remain with the committed 2.62–2.80s advance. The reservation is consumed before either branch. Silent Draw's normal two-cut variant is announced before contact.\n\n"
	text += "Sword beats use >=340ms spacing where a fresh deflection is needed, retaining the shared 180ms input window and 260ms parry reaction. These retimings replace the tighter proposals in ISSHIN.md so repeated guard inputs can succeed at 30Hz; the sequence tests exercise real guard commands, not an enlarged deflect timer.\n\n"
	text += "Storm-Spear Verdict below 35% final-heart vitality uses one 1.85s lane contact, charged steel and a brighter lane, ending 2.75s. Last Breath Reprise requires strict <35% vitality and reserves its one use at selection, retaining that reservation on interruption. Its final overhead holds from 1.95s to 2.40s, hits at 2.48s and recovers until 3.35s. No extra heart or lightning-return input was added.\n\n"
	text += "See [implementation evidence](isshin/IMPLEMENTATION.md) and [next graphics quality target](art_overhaul/NEXT_GRAPHICS_TARGET.md). Optional S07/S08, P07/P08 and L03 remain unimplemented; the mixed P02 string has no hidden optional thrust.\n"
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("Updated canonical runtime recipes: ",BossMoveCatalog.MOVES.size()," definitions; 14 Oath timelines")
	quit()
