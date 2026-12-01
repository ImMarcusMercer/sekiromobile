extends SceneTree
func _initialize() -> void:
	var suffix := "before" if "--before" in OS.get_cmdline_user_args() else "after"
	var out := "res://docs/combat_polish_evidence/rules-"+suffix+".json"
	var file := FileAccess.open(out,FileAccess.WRITE)
	file.store_string(JSON.stringify({"fingerprint":NetworkManager.fingerprint(),"rules":NetworkManager.compatibility_rules()},"\t"));file.close()
	print("RULES ",suffix," ",NetworkManager.fingerprint())
	quit()
