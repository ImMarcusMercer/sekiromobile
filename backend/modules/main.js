// Nakama private-practice services. No rewards, rating or owned inventory.
var MB_CONTRACT = "mortal-blade-enemy-block-25";
var MB_SYSTEM = "00000000-0000-0000-0000-000000000000";
var MB_ROOM_TTL = 600;
var MB_LEASE_TTL = 30;
function mbError(code, message) { throw {code: code, message: message}; }
function mbNow() { return Math.floor(Date.now() / 1000); }
function mbUser(ctx) { if (!ctx.userId) mbError(16, "Account session required"); return ctx.userId; }
function mbBody(payload) {
    if (!payload || payload.length > 8192) mbError(3, "Invalid request");
    var body;
    try { body = JSON.parse(payload); } catch (e) { mbError(3, "Invalid request"); }
    if (!body || typeof body !== "object" || Array.isArray(body)) mbError(3, "Invalid request");
    return body;
}
function mbRead(nk, collection, key) {
    var rows = nk.storageRead([{collection: collection, key: key, userId: MB_SYSTEM}]);
    return rows.length ? rows[0] : null;
}
function mbWrite(previous, collection, key, value) {
    return {collection: collection, key: key, userId: MB_SYSTEM, value: value,
        version: previous ? previous.version : "*", permissionRead: 0, permissionWrite: 0};
}
function mbCommit(nk, writes) {
    // Multi-object storage writes are transactional; retry CAS conflicts afresh.
    try { nk.storageWrite(writes); return true; } catch (e) { return false; }
}
function mbCode(value) {
    if (typeof value !== "string" || !/^[a-f0-9]{12}$/.test(value)) mbError(3, "Invalid room code");
    return value;
}
function mbFingerprint(value) {
    if (typeof value !== "string" || !/^[a-f0-9]{64}$/.test(value)) mbError(3, "Invalid combat rules");
    return value;
}
function mbLiveRoom(nk, code) {
    var rec = mbRead(nk, "mb_rooms", mbCode(code));
    if (!rec || rec.value.expires <= mbNow() || rec.value.status === "closed") mbError(5, "Room unavailable");
    return rec;
}
function mbPublicRoom(room) {
    // Allowlist: never expose proof secrets or ticket consumption records.
    return {id: room.id, code: room.code, mode: "private_room", owner: room.owner,
        users: room.users, status: room.status, rules: room.rules, region: room.region,
        expires: room.expires, server: room.server ? mbPublicEndpoint(room.server) : null};
}
function mbPublicEndpoint(server) {
    return {id: server.id, host: server.host, port: server.port,
        transport: server.transport, tls_name: server.tls_name, tls_certificate: server.tls_certificate};
}
function mbValidateTransport(body) {
    if (body.transport !== "enet-dtls-v1" || typeof body.tls_name !== "string" ||
        body.tls_name.length > 253 || !/^[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?$/.test(body.tls_name) ||
        /\.\.|\.-|-\./.test(body.tls_name) || typeof body.tls_certificate !== "string" ||
        body.tls_certificate.length > 4096 || body.tls_certificate.indexOf("-----BEGIN CERTIFICATE-----\n") !== 0 ||
        !/-----END CERTIFICATE-----\s*$/.test(body.tls_certificate) || body.tls_certificate.indexOf("PRIVATE KEY") >= 0)
        mbError(3, "Verified DTLS endpoint required");
}
function mbActive(nk, user, code) {
    var lock = mbRead(nk, "mb_active", user);
    if (lock && lock.value.expires > mbNow() && lock.value.code !== code) mbError(6, "Already in a private room");
    return lock;
}
function mbLock(lock, user, room) { return mbWrite(lock, "mb_active", user, {code: room.code, expires: room.expires}); }
function mbAllowServer(ctx, body) {
    if (ctx.userId) mbError(7, "Server credentials required");
    if (typeof body.server_id !== "string" || (ctx.env.MB_SERVER_IDS || "").split(",").indexOf(body.server_id) < 0) mbError(7, "Server not allowlisted");
    if (typeof body.boot !== "string" || !/^[a-f0-9]{32}$/.test(body.boot)) mbError(3, "Invalid server generation");
}
function mbOwnedServer(ctx, nk, body) {
    mbAllowServer(ctx, body);
    var server = mbRead(nk, "mb_servers", body.server_id);
    if (!server || server.value.boot !== body.boot) mbError(7, "Server generation changed");
    return server;
}
function mbCloseWrites(nk, rec, reason) {
    var room = rec.value; room.status = "closed"; room.reason = reason;
    var writes = [mbWrite(rec, "mb_rooms", room.code, room)];
    room.users.forEach(function (user) {
        var lock = mbRead(nk, "mb_active", user);
        if (lock && lock.value.code === room.code) writes.push(mbWrite(lock, "mb_active", user, {code: "", expires: 0}));
    });
    return writes;
}
function mortalBladeStatus(ctx, logger, nk, payload) {
    mbUser(ctx);
    return JSON.stringify({schema: 2, combat_contract: MB_CONTRACT, accounts: true,
        private_internet: false, private_room_api: true, classic: false, ranked: false,
        protected_game_transport: "enet-dtls-v1", reason: "hosting_and_reconnect_pending"});
}
function mbRoomCreate(ctx, logger, nk, payload) {
    var user = mbUser(ctx), body = mbBody(payload), rules = mbFingerprint(body.rules);
    if (typeof body.region !== "string" || !/^[a-z0-9-]{1,24}$/.test(body.region)) mbError(3, "Invalid region");
    for (var attempt = 0; attempt < 4; attempt++) {
        var lock = mbActive(nk, user, ""), id = nk.uuidv4().replace(/-/g, ""), code = id.slice(0, 12);
        var room = {id: id, code: code, owner: user, users: [user], status: "waiting",
            rules: rules, region: body.region, expires: mbNow() + MB_ROOM_TTL, server: null, tickets: {}};
        if (mbCommit(nk, [mbWrite(null, "mb_rooms", code, room), mbLock(lock, user, room)])) return JSON.stringify(mbPublicRoom(room));
    }
    mbError(10, "Room changed; retry");
}
function mbRoomJoin(ctx, logger, nk, payload) {
    var user = mbUser(ctx), body = mbBody(payload), code = mbCode(body.code);
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbLiveRoom(nk, code), room = rec.value;
        if (room.rules !== mbFingerprint(body.rules)) mbError(9, "Incompatible combat rules");
        if (room.users.indexOf(user) >= 0) return JSON.stringify(mbPublicRoom(room));
        if (room.status !== "waiting" || room.users.length !== 1) mbError(8, "Room full or allocated");
        var lock = mbActive(nk, user, code); room.users.push(user);
        if (mbCommit(nk, [mbWrite(rec, "mb_rooms", code, room), mbLock(lock, user, room)])) return JSON.stringify(mbPublicRoom(room));
    }
    mbError(10, "Room changed; retry");
}
function mbRoomGet(ctx, logger, nk, payload) {
    var user = mbUser(ctx), room = mbLiveRoom(nk, mbBody(payload).code).value;
    if (room.users.indexOf(user) < 0) mbError(5, "Room unavailable");
    return JSON.stringify(mbPublicRoom(room));
}
function mbRoomCurrent(ctx, logger, nk, payload) {
    var user = mbUser(ctx), active = mbRead(nk, "mb_active", user);
    if (!active || active.value.expires <= mbNow() || !active.value.code) return JSON.stringify({room: null});
    var rec = mbRead(nk, "mb_rooms", active.value.code);
    if (!rec || rec.value.status === "closed" || rec.value.expires <= mbNow() || rec.value.users.indexOf(user) < 0) return JSON.stringify({room: null});
    return JSON.stringify({room: mbPublicRoom(rec.value)});
}
function mbRoomLeave(ctx, logger, nk, payload) {
    var user = mbUser(ctx), code = mbCode(mbBody(payload).code);
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbRead(nk, "mb_rooms", code);
        if (!rec || rec.value.users.indexOf(user) < 0) mbError(5, "Room unavailable");
        if (rec.value.status === "closed") return JSON.stringify({closed: true});
        // Any member closes private practice. Capacity remains reserved until
        // the process acknowledges recycling (or its lease expires).
        if (mbCommit(nk, mbCloseWrites(nk, rec, "member_left"))) return JSON.stringify({closed: true});
    }
    mbError(10, "Room changed; retry");
}
function mbRoomAllocate(ctx, logger, nk, payload) {
    var user = mbUser(ctx), code = mbCode(mbBody(payload).code);
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbLiveRoom(nk, code), room = rec.value;
        if (room.owner !== user) mbError(7, "Only owner can allocate");
        if (room.status === "allocated") return JSON.stringify(mbPublicRoom(room));
        if (room.users.length !== 2) mbError(9, "Two members required");
        var ids = (ctx.env.MB_SERVER_IDS || "").split(","), chosen = null;
        for (var index = 0; index < ids.length; index++) {
            var candidate = mbRead(nk, "mb_servers", ids[index]);
            if (candidate && candidate.value.status === "idle" && candidate.value.lease_until > mbNow() + 5 &&
                candidate.value.rules === room.rules && candidate.value.region === room.region &&
                candidate.value.transport === "enet-dtls-v1") { chosen = candidate; break; }
        }
        if (!chosen) mbError(14, "No compatible server available; retry or cancel");
        var server = chosen.value; room.status = "allocated"; room.expires = mbNow() + MB_ROOM_TTL;
        room.server = mbPublicEndpoint(server); room.server.boot = server.boot;
        server.status = "allocated"; server.room = code;
        var writes = [mbWrite(rec, "mb_rooms", code, room), mbWrite(chosen, "mb_servers", server.id, server)];
        room.users.forEach(function (member) { writes.push(mbLock(mbActive(nk, member, code), member, room)); });
        if (mbCommit(nk, writes)) return JSON.stringify(mbPublicRoom(room));
    }
    mbError(10, "Allocation changed; retry");
}
function mbTicketKey(ctx) {
    var key = ctx.env.MB_JOIN_SIGNING_KEY || "";
    if (key.length < 32) mbError(14, "Admission not configured"); return key;
}
function mbSame(left, right) {
    if (typeof left !== "string" || typeof right !== "string" || left.length !== right.length) return false;
    var diff = 0; for (var i = 0; i < left.length; i++) diff |= left.charCodeAt(i) ^ right.charCodeAt(i);
    return diff === 0;
}
function mbSignedTicket(ctx, nk, claims) {
    // PostgreSQL JSONB does not preserve insertion order. Use a fixed field
    // order so retrying an unconsumed ticket returns the same signed bytes.
    var encoded = nk.base64Encode(JSON.stringify(claims,
        ["v","mode","match","code","account","slot","server","boot","rules","nonce","exp"]), false);
    return encoded + "." + nk.base16Encode(nk.hmacSha256Hash(encoded, mbTicketKey(ctx)));
}
function mbRoomTicket(ctx, logger, nk, payload) {
    var user = mbUser(ctx), code = mbCode(mbBody(payload).code);
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbLiveRoom(nk, code), room = rec.value, slot = room.users.indexOf(user);
        if (slot < 0 || room.status !== "allocated") mbError(7, "Allocated membership required");
        var server = mbRead(nk, "mb_servers", room.server.id);
        if (!server || server.value.boot !== room.server.boot || server.value.room !== code || server.value.lease_until <= mbNow()) mbError(14, "Server unavailable");
        var item = room.tickets[String(slot)];
        if (item && item.binding) mbError(9, "Already admitted; reconnect unavailable");
        if (!item || item.claims.exp <= mbNow()) {
            var ttl = Math.max(2, Math.min(45, Number(ctx.env.MB_JOIN_TTL_SEC || 45)));
            var claims = {v: 1, mode: "private_room", match: room.id, code: code, account: user,
                slot: slot, server: room.server.id, boot: room.server.boot, rules: room.rules,
                nonce: nk.uuidv4().replace(/-/g, ""), exp: mbNow() + ttl};
            item = {claims: claims, secret: nk.uuidv4().replace(/-/g, "") + nk.uuidv4().replace(/-/g, ""), binding: ""};
            room.tickets[String(slot)] = item;
            if (!mbCommit(nk, [mbWrite(rec, "mb_rooms", code, room)])) continue;
        }
        return JSON.stringify({ticket: mbSignedTicket(ctx, nk, item.claims), join_secret: item.secret,
            expires: item.claims.exp, nonce: item.claims.nonce, match: room.id,
            server: mbPublicEndpoint(room.server)});
    }
    mbError(10, "Ticket changed; retry");
}
function mbServerRegister(ctx, logger, nk, payload) {
    var body = mbBody(payload); mbAllowServer(ctx, body); mbFingerprint(body.rules);
    mbValidateTransport(body);
    if (typeof body.host !== "string" || !/^[0-9.]{7,15}$/.test(body.host) ||
        typeof body.port !== "number" || body.port % 1 || body.port < 1024 || body.port > 65535 ||
        typeof body.region !== "string" || !/^[a-z0-9-]{1,24}$/.test(body.region)) mbError(3, "Invalid endpoint");
    var octets = body.host.split(".");
    if (octets.length !== 4 || Number(octets[0]) <= 0 || Number(octets[0]) >= 224 ||
        octets.some(function (part) { return !/^[0-9]{1,3}$/.test(part) || Number(part) > 255; })) mbError(3, "Invalid IPv4 endpoint");
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbRead(nk, "mb_servers", body.server_id), writes = [];
        if (rec && rec.value.lease_until > mbNow() && !(rec.value.draining && !rec.value.room)) {
            if (rec.value.boot !== body.boot) mbError(6, "Server generation already live");
            ["host","port","rules","region","transport","tls_name","tls_certificate"].forEach(function (key) {
                if (rec.value[key] !== body[key]) mbError(6, "Live endpoint changed; drain and restart the server");
            });
            return JSON.stringify({registered: true});
        }
        if (rec && rec.value.room) {
            var previous = mbRead(nk, "mb_rooms", rec.value.room);
            if (previous && previous.value.status !== "closed") writes = mbCloseWrites(nk, previous, "server_lease_expired");
        }
        writes.push(mbWrite(rec, "mb_servers", body.server_id, {id: body.server_id, boot: body.boot,
            host: body.host, port: body.port, rules: body.rules, region: body.region,
            transport: body.transport, tls_name: body.tls_name, tls_certificate: body.tls_certificate,
            lease_until: mbNow() + MB_LEASE_TTL, status: "idle", room: ""}));
        if (mbCommit(nk, writes)) return JSON.stringify({registered: true});
    }
    mbError(10, "Registration changed; retry");
}
function mbServerHeartbeat(ctx, logger, nk, payload) {
    var body = mbBody(payload);
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbOwnedServer(ctx, nk, body), server = rec.value, close = false;
        if (server.room) {
            var room = mbRead(nk, "mb_rooms", server.room);
            close = !room || room.value.status === "closed" || room.value.expires <= mbNow();
        }
        server.lease_until = server.draining && !server.room ? mbNow() : mbNow() + MB_LEASE_TTL;
        if (mbCommit(nk, [mbWrite(rec, "mb_servers", server.id, server)])) return JSON.stringify({room: server.room, recycle: close, shutdown: !!server.draining && !server.room});
    }
    mbError(10, "Heartbeat changed; retry");
}
function mbServerRelease(ctx, logger, nk, payload) {
    var body = mbBody(payload);
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbOwnedServer(ctx, nk, body), server = rec.value, writes = [];
        if (server.room !== body.code) mbError(9, "Allocation changed");
        if (server.room) {
            var room = mbRead(nk, "mb_rooms", server.room);
            if (room && room.value.status !== "closed") writes = mbCloseWrites(nk, room, "server_recycled");
        }
        server.room = ""; server.status = server.draining ? "draining" : "idle";
        server.lease_until = server.draining ? mbNow() : mbNow() + MB_LEASE_TTL;
        writes.push(mbWrite(rec, "mb_servers", server.id, server));
        if (mbCommit(nk, writes)) return JSON.stringify({released: true});
    }
    mbError(10, "Release changed; retry");
}
function mbServerDrain(ctx, logger, nk, payload) {
    var body = mbBody(payload);
    for (var attempt = 0; attempt < 4; attempt++) {
        var rec = mbOwnedServer(ctx, nk, body), server = rec.value;
        server.draining = true; server.status = "draining";
        if (!server.room) server.lease_until = mbNow();
        if (mbCommit(nk, [mbWrite(rec, "mb_servers", server.id, server)])) return JSON.stringify({draining: true});
    }
    mbError(10, "Drain changed; retry");
}
function mbServerClaim(ctx, logger, nk, payload) {
    var body = mbBody(payload), serverRec = mbOwnedServer(ctx, nk, body), server = serverRec.value;
    if (server.lease_until <= mbNow()) mbError(14, "Server lease expired");
    if (typeof body.ticket !== "string" || body.ticket.length > 2048) mbError(3, "Invalid ticket");
    var parts = body.ticket.split(".");
    if (parts.length !== 2 || !mbSame(parts[1], nk.base16Encode(nk.hmacSha256Hash(parts[0], mbTicketKey(ctx))))) mbError(7, "Invalid ticket signature");
    var claims;
    try { claims = JSON.parse(nk.binaryToString(nk.base64Decode(parts[0]))); } catch (e) { mbError(3, "Invalid ticket"); }
    if (!claims || claims.v !== 1 || claims.mode !== "private_room" || typeof claims.slot !== "number" ||
        claims.slot % 1 || claims.slot < 0 || claims.slot > 1 || typeof claims.exp !== "number" ||
        claims.server !== server.id ||
        claims.boot !== server.boot || claims.rules !== server.rules || claims.exp <= mbNow()) mbError(7, "Ticket expired or incompatible");
    if (typeof body.challenge !== "string" || !/^[a-f0-9]{32}$/.test(body.challenge) ||
        typeof body.peer_id !== "number" || body.peer_id % 1 || body.peer_id <= 1 || body.peer_id > 2147483647) mbError(3, "Invalid connection binding");
    var binding = body.boot + ":" + body.challenge + ":" + body.peer_id;
    for (var attempt = 0; attempt < 4; attempt++) {
        // CAS the server too: release/reassignment must invalidate stale claims.
        serverRec = mbOwnedServer(ctx, nk, body); server = serverRec.value;
        if (server.room !== claims.code || server.lease_until <= mbNow()) mbError(7, "Wrong server allocation");
        var roomRec = mbLiveRoom(nk, claims.code), room = roomRec.value;
        if (room.id !== claims.match || room.status !== "allocated" || room.rules !== claims.rules ||
            !room.server || room.server.id !== server.id || room.server.boot !== body.boot || room.users[claims.slot] !== claims.account) mbError(7, "Wrong room or slot");
        var item = room.tickets[String(claims.slot)];
        if (!item || item.claims.nonce !== claims.nonce) mbError(7, "Ticket superseded");
        if (item.claims.exp !== claims.exp || item.claims.exp <= mbNow()) mbError(7, "Ticket expiry changed");
        var context = body.challenge + ":" + body.peer_id + ":" + claims.nonce;
        if (!mbSame(body.proof, nk.base16Encode(nk.hmacSha256Hash(context, item.secret)))) mbError(7, "Invalid connection proof");
        if (item.binding && item.binding !== binding) mbError(7, "Ticket replay rejected");
        var admission = {account: claims.account, slot: claims.slot, match: claims.match, code: claims.code};
        if (item.binding === binding) return JSON.stringify(admission);
        item.binding = binding;
        if (mbCommit(nk, [mbWrite(roomRec, "mb_rooms", room.code, room), mbWrite(serverRec, "mb_servers", server.id, server)])) return JSON.stringify(admission);
    }
    mbError(10, "Admission changed; retry");
}
function InitModule(ctx, logger, nk, initializer) {
    initializer.registerRpc("mb_status", mortalBladeStatus);
    initializer.registerRpc("mb_room_create", mbRoomCreate);
    initializer.registerRpc("mb_room_join", mbRoomJoin);
    initializer.registerRpc("mb_room_get", mbRoomGet);
    initializer.registerRpc("mb_room_current", mbRoomCurrent);
    initializer.registerRpc("mb_room_leave", mbRoomLeave);
    initializer.registerRpc("mb_room_allocate", mbRoomAllocate);
    initializer.registerRpc("mb_room_ticket", mbRoomTicket);
    initializer.registerRpc("mb_server_register", mbServerRegister);
    initializer.registerRpc("mb_server_heartbeat", mbServerHeartbeat);
    initializer.registerRpc("mb_server_release", mbServerRelease);
    initializer.registerRpc("mb_server_drain", mbServerDrain);
    initializer.registerRpc("mb_server_claim", mbServerClaim);
}
