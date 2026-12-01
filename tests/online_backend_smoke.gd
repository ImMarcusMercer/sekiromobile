extends SceneTree

func _initialize() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	check.call_deferred()

func delayed_login(client: OnlineBackendClient, email: String, password: String, completion: Dictionary) -> void:
	completion.result = await client.authenticate_email(email,password)
	completion.done = true

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("online_backend")
	var before := JSON.stringify(PlayerProgress.current().data)
	var client := OnlineBackendClient.new()
	root.add_child(client)
	assert(not client.configure("http://example.com:7350","key",true),"Remote HTTP credentials must be rejected")
	assert(not client.configure("https://example.com/path","key"))
	assert(not client.configure("https://user:secret@example.com","key"))
	assert(client.configure(OS.get_environment("MB_TEST_BACKEND"),"mortal-blade-dev-client",true))
	var unauthorized := await client.request_json("/v2/rpc/mb_status",HTTPClient.METHOD_POST,"{}",client.basic_authorization())
	assert(not unauthorized.ok,"Feature RPC requires an authenticated account session")
	var password := OS.get_environment("MB_TEST_PASSWORD")
	var suffix := OS.get_environment("MB_TEST_SUFFIX")
	var first := await client.authenticate_email("mb_"+suffix+"@example.invalid",password,true,"mb_"+suffix)
	assert(first.ok,"Real Nakama account creation must pass")
	assert(not first.data.has("token") and not client.token.is_empty())
	var account := await client.get_account()
	assert(account.ok and account.data.user.username == "mb_"+suffix)
	var first_id: String = account.data.user.id
	var old_token := client.token
	var refreshed := await client.refresh_session()
	if not refreshed.ok: print("Refresh failure: ",refreshed.error," HTTP ",refreshed.status)
	assert(refreshed.ok and not client.refresh_token.is_empty())
	var status := await client.service_status()
	assert(status.ok and status.data.accounts and not status.data.private_internet and not status.data.ranked)
	assert(status.data.combat_contract == NetworkManager.BUILD_COMPATIBILITY)
	var result := await client.logout()
	assert(result.ok and client.token.is_empty() and client.refresh_token.is_empty())
	var revoked := await client.request_json("/v2/account",HTTPClient.METHOD_GET,null,"Bearer "+old_token)
	assert(not revoked.ok and revoked.status == 401,"Backend logout must revoke session access")
	var denied := await client.authenticate_email("mb_"+suffix+"@example.invalid",password+"wrong")
	assert(not denied.ok and client.token.is_empty())
	var login := await client.authenticate_email("mb_"+suffix+"@example.invalid",password)
	assert(login.ok)
	client.expires_at = 0
	assert((await client.get_account()).ok,"Expiring sessions must refresh before profile access")
	await client.logout()
	assert((await client.authenticate_email("mb2_"+suffix+"@example.invalid",password,true,"mb2_"+suffix)).ok)
	var second := await client.get_account()
	assert(second.ok and second.data.user.id != first_id,"Test accounts must remain distinct")
	await client.logout()
	var completion := {"done":false}
	delayed_login(client,"mb_"+suffix+"@example.invalid",password,completion)
	assert(client.busy)
	client.clear_session()
	while not completion.done: await process_frame
	assert(not completion.result.ok and client.token.is_empty(),"A late login response must not undo local logout")
	assert(before == JSON.stringify(PlayerProgress.current().data),"Backend login must not import or change campaign progress")
	client.queue_free()
	await process_frame
	print("PASS real Nakama/PostgreSQL: two accounts, login/rejection, profile, refresh/expiry, authenticated status RPC, logout/revocation, late-response cancellation, memory-only sessions and offline-save isolation")
	quit()
