extends "res://tests/progress_save_smoke.gd"

func check() -> void:
	var styles := {}
	for id in range(1,6):
		var stage := CampaignCatalog.stage(id)
		assert(stage.id == id and not str(stage.goal).is_empty())
		styles[stage.style] = true
		print("R1.2 stage ", id, ": ", stage.title, " / ", stage.style, " / ", stage.goal)
	assert(styles.size() == 5)
	print("PASS R1.2 desktop catalog: five stages with distinct enemy styles and goals; difficulty balance not measured")
	await super.check()
