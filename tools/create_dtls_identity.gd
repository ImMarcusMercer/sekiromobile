extends SceneTree

# Operator utility. Never called by a client, menu, or game export.
# godot --headless --path . --script res://tools/create_dtls_identity.gd -- --name game.example.com --output C:/MortalBlade/private
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var name_ := ""
	var directory := ""
	for index in range(args.size()-1):
		if args[index] == "--name": name_ = args[index+1]
		elif args[index] == "--output": directory = args[index+1]
	var probe := {"transport":OnlineTransport.VERSION,"tls_name":name_,"tls_certificate":"-----BEGIN CERTIFICATE-----\nAA==\n-----END CERTIFICATE-----\n"}
	if directory.is_empty() or not directory.is_absolute_path() or directory.begins_with("res://") or directory.begins_with("user://") or not OnlineTransport.valid_descriptor(probe):
		push_error("Provide --name with a DNS-style identity and --output with an absolute private directory.")
		quit(1)
		return
	var key_path := directory.path_join("game.key")
	var certificate_path := directory.path_join("game.crt")
	if FileAccess.file_exists(key_path) or FileAccess.file_exists(certificate_path):
		push_error("Identity already exists. Use a new directory; existing keys are never overwritten.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		quit(1)
		return
	var crypto := Crypto.new()
	var key := crypto.generate_rsa(3072)
	var now := Time.get_unix_time_from_system()
	var before := Time.get_datetime_string_from_unix_time(int(now)-300).replace("-","").replace(":","").replace("T","")
	var after := Time.get_datetime_string_from_unix_time(int(now)+90*86400).replace("-","").replace(":","").replace("T","")
	var certificate := crypto.generate_self_signed_certificate(key,"CN="+name_+",O=Mortal Blade,C=PH",before,after)
	if key == null or certificate == null or key.save(key_path) != OK or certificate.save(certificate_path) != OK:
		push_error("Could not save the identity. Inspect the private output directory before retrying.")
		quit(1)
		return
	print("Created 90-day DTLS identity for ",name_," in ",directory,". Keep game.key on the dedicated server only.")
	quit()
