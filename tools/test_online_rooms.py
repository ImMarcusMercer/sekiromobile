"""Real local Nakama room/CAS/admission tests. Private test secrets stay in env."""
import argparse
import base64
from concurrent.futures import ThreadPoolExecutor
import hashlib
import hmac
import json
import os
from pathlib import Path
import secrets
import subprocess
import time
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
OPENER = urllib.request.build_opener(urllib.request.ProxyHandler({}))


def request(path, auth, body, method="POST"):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(os.environ["MB_BACKEND_URL"]+path, data,
        {"Content-Type":"application/json", "Authorization":auth},method=method)
    try:
        with OPENER.open(req, timeout=10) as response:
            return response.status, json.loads(response.read())
    except urllib.error.HTTPError as error:
        return error.code, json.loads(error.read())


def basic(key):
    return "Basic "+base64.b64encode((key+":").encode()).decode()


def rpc(name, auth, payload, expected=200):
    status, data = request("/v2/rpc/"+name,auth,json.dumps(payload))
    assert status == expected, (name,status,expected,data.get("code"))
    return json.loads(data["payload"]) if status == 200 else data


def account(index):
    suffix = secrets.token_hex(5)
    email = f"rooms_{index}_{suffix}@example.invalid"
    password = secrets.token_hex(20)
    status,data = request("/v2/account/authenticate/email?create=true",basic("mortal-blade-dev-client"),
                        {"email":email,"password":password})
    assert status == 200
    return {"auth":"Bearer "+data["token"],"email":email,"password":password}


def signed(claims):
    encoded = base64.b64encode(json.dumps(claims,separators=(",",":")).encode()).decode().rstrip("=")
    signature = hmac.new(os.environ["MB_TEST_SIGNING_KEY"].encode(),encoded.encode(),hashlib.sha256).hexdigest()
    return encoded+"."+signature


def proof(bundle, challenge, peer):
    context = f"{challenge}:{peer}:{bundle['nonce']}"
    return hmac.new(bundle["join_secret"].encode(),context.encode(),hashlib.sha256).hexdigest()


def transport_descriptor():
    return {"transport":"enet-dtls-v1", "tls_name":os.environ["MB_DTLS_NAME"],
            "tls_certificate":Path(os.environ["MB_DTLS_CERT_PATH"]).read_text(encoding="utf-8")}


def clean_game_log(text, recycled_server=False):
    # After a socket is recycled, an in-flight record from its former DTLS
    # session can reach the new listener. mbedTLS rejects it before ENet; Godot
    # logs SSL_UNEXPECTED_MESSAGE (-0x7700). Allow only this exact diagnostic
    # on recycled servers. Certificate, RPC, script and other errors still fail.
    errors = [line for line in text.splitlines() if line.startswith("ERROR:")]
    return "SCRIPT ERROR:" not in text and "WARNING:" not in text and all(recycled_server and line == "ERROR: TLS handshake error: -30464" for line in errors)


def api_checks():
    users = [account(i) for i in range(7)]
    auth = [user["auth"] for user in users]
    admin = basic(os.environ["MB_BACKEND_RUNTIME_KEY"])
    rules = "a"*64
    room = rpc("mb_room_create",auth[0],{"rules":rules,"region":"local"})
    code = room["code"]
    assert "tickets" not in room and len(code) == 12
    assert rpc("mb_room_current",auth[0],{})["room"]["code"]==code
    assert rpc("mb_room_current",auth[1],{})["room"] is None
    # An omitted owner selects system-owned storage. Explicit nil UUID is
    # rejected by Nakama's client API before storage permissions are evaluated.
    status,hidden=request("/v2/storage",auth[1],{"object_ids":[{"collection":"mb_rooms","key":code}]})
    assert status==200 and not hidden.get("objects"), ("storage visibility",status,hidden.get("code"),len(hidden.get("objects",[])))
    # A malicious client can only create an object in its own namespace. It
    # cannot mutate the system-owned authoritative record using the same key.
    status,_=request("/v2/storage",auth[1],{"objects":[{"collection":"mb_rooms","key":code,"value":json.dumps({"users":[],"status":"allocated"}),"permission_read":2,"permission_write":1}]},"PUT")
    assert status==200
    assert rpc("mb_room_get",auth[0],{"code":code})["users"]==room["users"]
    rpc("mb_room_create",auth[0],{"rules":rules,"region":"local"},409)
    rpc("mb_room_join",auth[1],{"code":code,"rules":"b"*64},400)
    rpc("mb_room_join",auth[1],{"code":code,"rules":rules})
    assert len(rpc("mb_room_join",auth[1],{"code":code,"rules":rules})["users"]) == 2
    rpc("mb_room_join",auth[2],{"code":code,"rules":rules},429)
    rpc("mb_room_get",auth[2],{"code":code},404)
    rpc("mb_room_ticket",auth[2],{"code":code},403)
    rpc("mb_room_allocate",auth[1],{"code":code},403)
    rpc("mb_room_allocate",auth[0],{"code":code},503)
    generation = secrets.token_hex(16)
    registration = {"server_id":"fixture-1","boot":generation,"host":"127.0.0.1",
                    "port":18877,"region":"local","rules":rules}
    registration.update(transport_descriptor())
    rpc("mb_server_register",auth[0],registration,403)
    rpc("mb_server_register",admin,dict(registration,server_id="unlisted"),403)
    rpc("mb_server_register",admin,dict(registration,host="999.999.999.999"),400)
    rpc("mb_server_register",admin,dict(registration,transport="enet-plain"),400)
    rpc("mb_server_register",admin,dict(registration,tls_name="https://invalid/path"),400)
    rpc("mb_server_register",admin,dict(registration,tls_certificate="missing"),400)
    rpc("mb_server_register",admin,registration)
    rpc("mb_server_register",admin,dict(registration,tls_name="different.test"),409)
    rpc("mb_server_register",admin,dict(registration,boot=secrets.token_hex(16)),409)
    allocated = rpc("mb_room_allocate",auth[0],{"code":code})
    assert rpc("mb_room_allocate",auth[0],{"code":code})["id"] == allocated["id"]
    assert allocated["server"]["id"] == "fixture-1"
    assert all(allocated["server"][key] == value for key,value in transport_descriptor().items())
    bundle = rpc("mb_room_ticket",auth[0],{"code":code})
    assert bundle["server"] == allocated["server"]
    assert rpc("mb_room_ticket",auth[0],{"code":code})["ticket"] == bundle["ticket"]
    challenge = secrets.token_hex(16)
    claim = {"server_id":"fixture-1","boot":generation,"ticket":bundle["ticket"],
             "proof":proof(bundle,challenge,1234),"challenge":challenge,"peer_id":1234}
    rpc("mb_server_claim",auth[0],claim,403)
    rpc("mb_server_claim",admin,dict(claim,proof="0"*64),403)
    rpc("mb_server_claim",admin,dict(claim,ticket=bundle["ticket"]+"0"),403)
    claims = json.loads(base64.b64decode(bundle["ticket"].split(".")[0]+"==="))
    for replacement in [{"exp":int(time.time())-1},{"match":"0"*32},{"slot":1},{"rules":"b"*64},{"mode":"ranked"}]:
        rpc("mb_server_claim",admin,dict(claim,ticket=signed(dict(claims,**replacement))),403)
    admission = rpc("mb_server_claim",admin,claim)
    assert admission["slot"] == 0 and admission["match"] == room["id"]
    assert rpc("mb_server_claim",admin,claim) == admission, "Same connection claim must be idempotent"
    rpc("mb_server_claim",admin,dict(claim,peer_id=5678,proof=proof(bundle,challenge,5678)),403)
    rpc("mb_room_ticket",auth[0],{"code":code},400)
    rpc("mb_room_leave",auth[1],{"code":code})
    assert rpc("mb_room_current",auth[0],{})["room"] is None
    assert rpc("mb_server_heartbeat",admin,{"server_id":"fixture-1","boot":generation})["recycle"]
    rpc("mb_server_release",admin,{"server_id":"fixture-1","boot":generation,"code":code})
    # Competing allocations cannot reserve the same process twice.
    rooms=[]
    for owner,guest in [(0,1),(2,3)]:
        created=rpc("mb_room_create",auth[owner],{"rules":rules,"region":"local"})
        rpc("mb_room_join",auth[guest],{"code":created["code"],"rules":rules})
        rooms.append((owner,created["code"]))
    def allocate(pair):
        owner,room_code=pair
        return request("/v2/rpc/mb_room_allocate",auth[owner],json.dumps({"code":room_code}))[0]
    with ThreadPoolExecutor(max_workers=2) as pool:
        statuses=list(pool.map(allocate,rooms))
    assert sorted(statuses)==[200,503], statuses
    winning=rooms[statuses.index(200)][1]
    for owner,room_code in rooms: rpc("mb_room_leave",auth[owner],{"code":room_code})
    rpc("mb_server_release",admin,{"server_id":"fixture-1","boot":generation,"code":winning})
    # Two guests race for one room slot; no third member or partial account lock.
    race=rpc("mb_room_create",auth[4],{"rules":rules,"region":"local"})
    def join(index):
        return request("/v2/rpc/mb_room_join",auth[index],json.dumps({"code":race["code"],"rules":rules}))[0]
    with ThreadPoolExecutor(max_workers=2) as pool: statuses=list(pool.map(join,[5,6]))
    assert sorted(statuses)==[200,429], statuses
    assert len(rpc("mb_room_get",auth[4],{"code":race["code"]})["users"])==2
    rpc("mb_room_leave",auth[4],{"code":race["code"]})
    rpc("mb_server_drain",admin,{"server_id":"fixture-1","boot":generation})
    assert rpc("mb_server_heartbeat",admin,{"server_id":"fixture-1","boot":generation})["shutdown"]
    print("PASS private rooms API: membership, duplicate joins/active locks, full/mismatch rejection, unavailable capacity, server allowlist/generation, atomic allocation/join races, signed/expired/forged/wrong-slot tickets, challenge proof, idempotent consume, replay rejection and cancellation/release",flush=True)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    parser.add_argument("--output",required=True,type=Path)
    parser.add_argument("--menu",action="store_true")
    args=parser.parse_args()
    args.output = args.output.resolve()
    identity = args.output/"dtls-identity"
    env = dict(os.environ,MB_TEST_TLS_DIR=str(identity))
    with (args.output/"dtls-fixture.log").open("w",encoding="utf-8") as log:
        subprocess.run([args.godot,"--headless","--path",str(ROOT),"--script",
            "res://tests/online_transport_smoke.gd","--","--write-fixture"],env=env,
            creationflags=subprocess.CREATE_NO_WINDOW,stdout=log,stderr=subprocess.STDOUT,check=True,timeout=20)
    os.environ.update(MB_DTLS_NAME="mb-local.test",MB_DTLS_KEY_PATH=str(identity/"game.key"),MB_DTLS_CERT_PATH=str(identity/"game.crt"))
    try:
        api_checks()
        enet_checks(args.godot,args.output)
        if args.menu: menu_checks(args.godot,args.output)
    finally:
        (identity/"game.key").unlink(missing_ok=True)


def enet_checks(godot, output):
    owned=[]
    game_port=19377
    server_env=dict(os.environ,MB_SERVER_ID="local-1",MB_SERVER_PUBLIC_IPV4="127.0.0.1",
                    MB_SERVER_REGION="local",MB_TEST_GAME_PORT=str(game_port))
    client_base={key:value for key,value in server_env.items()
                 if key not in {"MB_BACKEND_RUNTIME_KEY","MB_TEST_SIGNING_KEY","MB_SERVER_ID","MB_DTLS_KEY_PATH"}}
    def launch(label, env, flags):
        path=output/(label+".log")
        handle=path.open("w",encoding="utf-8")
        process=subprocess.Popen([godot,"--headless","--path",str(ROOT),"--script",
            "res://tests/online_admission_smoke.gd","--",*flags],env=env,
            creationflags=subprocess.CREATE_NO_WINDOW,stdout=handle,stderr=subprocess.STDOUT)
        owned.append((process,handle,path))
        return process,path
    def completed(process,path):
        process.wait(timeout=40)
        text=path.read_text(encoding="utf-8")
        assert process.returncode == 0 and "PASS ONLINE" in text and clean_game_log(text,path.name=="online-enet-server.log"), path
        print(path.name+": PASS")
    try:
        server,server_path=launch("online-enet-server",server_env,["--server","--online-server","--bind","127.0.0.1","--port",str(game_port)])
        deadline=time.monotonic()+18
        rules=None
        while time.monotonic()<deadline:
            text=server_path.read_text(encoding="utf-8")
            if "ONLINE_ADMISSION_READY rules=" in text:
                rules=text.split("ONLINE_ADMISSION_READY rules=")[1].split()[0]
                break
            if server.poll() is not None: break
            time.sleep(.1)
        assert rules and len(rules)==64, server_path
        rejected,path=launch("online-enet-no-ticket",client_base,["--reject-no-ticket"])
        completed(rejected,path)
        users=[account(10),account(11)]
        room=rpc("mb_room_create",users[0]["auth"],{"rules":rules,"region":"local"})
        rpc("mb_room_join",users[1]["auth"],{"code":room["code"],"rules":rules})
        allocated=rpc("mb_room_allocate",users[0]["auth"],{"code":room["code"]})
        assert allocated["server"]["id"]=="local-1"
        clients=[]
        for index,user in enumerate(users):
            env=dict(client_base,MB_TEST_EMAIL=user["email"],MB_TEST_PASSWORD=user["password"],MB_TEST_ROOM_CODE=room["code"])
            clients.append(launch(f"online-enet-client{index}",env,[]))
        for client,path in clients: completed(client,path)
        completed(server,server_path)
        print("PASS private rooms ENet: real Nakama accounts/allocation/tickets, rejected unauthenticated connection, two admitted clients, authoritative combat startup/input and reusable dedicated process")
    finally:
        for process,handle,path in owned:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=10)
            handle.close()


def menu_checks(godot, output):
    owned=[]
    port=19378
    server_env=dict(os.environ,MB_SERVER_ID="local-1",MB_SERVER_PUBLIC_IPV4="127.0.0.1",
                    MB_SERVER_REGION="local",MB_TEST_GAME_PORT=str(port),MB_TEST_TIMEOUT="75")
    client_base={key:value for key,value in server_env.items()
                 if key not in {"MB_BACKEND_RUNTIME_KEY","MB_TEST_SIGNING_KEY","MB_SERVER_ID","MB_DTLS_KEY_PATH"}}
    exchange=output/"ui-room-code.txt"
    def launch(label, script, env, flags, headless=True):
        path=output/(label+".log"); handle=path.open("w",encoding="utf-8")
        process=subprocess.Popen([godot,*(["--headless"] if headless else []),"--path",str(ROOT),"--script",script,"--",*flags],
            env=env,creationflags=subprocess.CREATE_NO_WINDOW,stdout=handle,stderr=subprocess.STDOUT)
        owned.append((process,handle,path)); return process,path
    try:
        server,path=launch("online-ui-server","res://tests/online_admission_smoke.gd",server_env,
            ["--server","--online-server","--bind","127.0.0.1","--port",str(port)])
        deadline=time.monotonic()+18
        while time.monotonic()<deadline:
            if "ONLINE_ADMISSION_READY" in path.read_text(encoding="utf-8"): break
            if server.poll() is not None: break
            time.sleep(.1)
        assert "ONLINE_ADMISSION_READY" in path.read_text(encoding="utf-8"),path
        clients=[]
        for index in range(2):
            suffix=secrets.token_hex(5)
            env=dict(client_base,MB_TEST_EMAIL=f"ui_{suffix}@example.invalid",MB_TEST_PASSWORD=secrets.token_hex(20),
                MB_TEST_USERNAME="ui_"+suffix,MB_TEST_OWNER=str(1-index),MB_TEST_ROOM_EXCHANGE=str(exchange),
                MB_TEST_SCREENSHOTS=str(output/"screenshots"))
            clients.append(launch(f"online-ui-client{index}","res://tests/online_menu_integration.gd",env,[],False))
        for process,path in [*clients,(server,path)]:
            process.wait(timeout=80)
            text=path.read_text(encoding="utf-8")
            assert process.returncode==0 and "PASS ONLINE" in text and clean_game_log(text,path.name=="online-ui-server.log"),path
            print(path.name+": PASS",flush=True)
        print("PASS private rooms menu: graphical production-menu widgets through real backend allocation/admission, combat entry/return, cleanup and logout",flush=True)
        user=account(30)
        owner=account(31)
        # No allocation is needed to test a late join's membership/lock cleanup.
        # Cancellation client uses the real fingerprint. Obtain it from the
        # graphical server's registration line, not a hardcoded platform hash.
        server_text=(output/"online-ui-server.log").read_text(encoding="utf-8")
        rules=server_text.split("ONLINE_ADMISSION_READY rules=")[1].split()[0]
        room=rpc("mb_room_create",owner["auth"],{"rules":rules,"region":"local"})
        restore_exchange=output/"ui-restore-exchange.txt"
        env=dict(client_base,MB_TEST_EMAIL=user["email"],MB_TEST_PASSWORD=user["password"],MB_TEST_INVITE_CODE=room["code"],
                 MB_TEST_RESTORE_EXCHANGE=str(restore_exchange))
        cancelled,path=launch("online-ui-cancel","res://tests/online_menu_cancellation.gd",env,[])
        deadline=time.monotonic()+55
        allocation=None
        generation=secrets.token_hex(16)
        admin=basic(os.environ["MB_BACKEND_RUNTIME_KEY"])
        while cancelled.poll() is None and time.monotonic()<deadline:
            if allocation is None and restore_exchange.exists() and restore_exchange.read_text()=="ready":
                rpc("mb_server_register",admin,{"server_id":"fixture-1","boot":generation,
                    "host":"127.0.0.1","port":18879,"region":"local","rules":rules,**transport_descriptor()})
                allocation=rpc("mb_room_create",user["auth"],{"rules":rules,"region":"local"})
                rpc("mb_room_join",owner["auth"],{"code":allocation["code"],"rules":rules})
                rpc("mb_room_allocate",user["auth"],{"code":allocation["code"]})
                restore_exchange.write_text(allocation["code"])
            time.sleep(.05)
        cancelled.wait(timeout=2)
        text=path.read_text(encoding="utf-8")
        assert cancelled.returncode==0 and "PASS ONLINE CANCEL" in text and "ERROR:" not in text and "WARNING:" not in text,path
        rpc("mb_room_get",owner["auth"],{"code":room["code"]},404)
        assert allocation is not None
        rpc("mb_room_get",user["auth"],{"code":allocation["code"]},404)
        rpc("mb_server_release",admin,{"server_id":"fixture-1","boot":generation,"code":allocation["code"]})
        rpc("mb_server_drain",admin,{"server_id":"fixture-1","boot":generation})
        print("online-ui-cancel.log: PASS (owner confirms cancelled join closed its room)",flush=True)
    finally:
        for process,handle,path in owned:
            if process.poll() is None:
                process.terminate(); process.wait(timeout=10)
            handle.close()


if __name__ == "__main__": main()
