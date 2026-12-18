const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

const runtimePath = path.join(__dirname, "..", "build", "index.js");
const runtime = fs.readFileSync(runtimePath, "utf8");

function createHarness() {
	const handlers = new Map();
	const matches = new Map();
	const initializer = {
		registerRpc: (name, handler) => handlers.set(name, handler),
		registerMatch: (name, handler) => matches.set(name, handler),
	};
	const logger = {info() {}, warn() {}, error() {}, debug() {}};
	const sandbox = vm.createContext({console, Date, JSON, Math, isFinite});
	vm.runInContext(runtime, sandbox, {filename: runtimePath});
	sandbox.InitModule({}, logger, {}, initializer);
	return {handlers, matches};
}

test("runtime registers account, room, social, status, and authoritative-match handlers", () => {
	const {handlers, matches} = createHarness();
	assert.deepEqual([...handlers.keys()], [
		"game_server_status",
		"game_register_profile",
		"game_profile_status",
		"game_save_snapshot",
		"game_load_snapshot",
		"game_create_room",
		"game_list_rooms",
		"game_invite_friend",
	]);
	assert.deepEqual([...matches.keys()], ["arena_fighter_match"]);
	assert.throws(() => handlers.get("game_server_status")({userId: ""}, {}, {}, "{}"));
	const result = JSON.parse(handlers.get("game_server_status")({userId: "test-user"}, {debug() {}}, {}, "{}"));
	assert.deepEqual(result, {service: "arena-fighter", runtimeVersion: 2});
});

test("profile registration validates the date and stores it privately", () => {
	const {handlers} = createHarness();
	const writes = [];
	const nk = {
		storageRead: (items) => writes.filter((item) => item.key === items[0].key),
		storageWrite: (items) => {
			for (const item of items) {
				const existing = writes.findIndex((write) => write.key === item.key && write.userId === item.userId);
				if (existing >= 0) writes.splice(existing, 1);
				writes.push(item);
			}
		},
	};
	const context = {userId: "test-user", username: "test_user"};
	const register = handlers.get("game_register_profile");
	assert.throws(() => register(context, {}, nk, JSON.stringify({birthDate: "2035-01-01"})));
	const result = JSON.parse(register(context, {}, nk, JSON.stringify({birthDate: "2001-09-24"})));
	assert.deepEqual(result, {registered: true});
	const registration = writes.find((item) => item.key === "registration");
	assert.deepEqual(JSON.parse(JSON.stringify(registration.value)), {birthDate: "2001-09-24"});
	assert.equal(registration.permissionRead, 0);
	assert.equal(registration.permissionWrite, 0);
	assert.throws(() => register(context, {}, nk, JSON.stringify({birthDate: "2002-01-01"})), /already complete/);
	const status = JSON.parse(handlers.get("game_profile_status")(context, {}, nk, "{}"));
	assert.deepEqual(status, {registered: true});
	assert.deepEqual(JSON.parse(handlers.get("game_profile_status")({userId: "new-user"}, {}, {storageRead: () => []}, "{}")), {registered: false});
});

test("profile registration rejects oversized payloads and rate-limits invalid attempts", () => {
	const {handlers} = createHarness();
	const writes = [];
	const nk = {
		storageRead: (items) => writes.filter((item) => item.key === items[0].key),
		storageWrite: (items) => {
			for (const item of items) {
				const existing = writes.findIndex((write) => write.key === item.key && write.userId === item.userId);
				if (existing >= 0) writes.splice(existing, 1);
				writes.push(item);
			}
		},
	};
	const register = handlers.get("game_register_profile");
	const context = {userId: "test-user", username: "test_user"};
	assert.throws(() => register(context, {}, nk, "x".repeat(4097)), /too large/);
	for (let attempt = 0; attempt < 5; attempt++) {
		assert.throws(() => register(context, {}, nk, JSON.stringify({birthDate: "2035-01-01"})), /future/);
	}
	assert.throws(() => register(context, {}, nk, JSON.stringify({birthDate: "2001-09-24"})), /Too many profile attempts/);
});

test("room creation validates capacity and creates the requested authoritative match", () => {
	const {handlers} = createHarness();
	const calls = [];
	const nk = {
		storageRead: () => [{value: {birthDate: "2001-09-24"}}],
		matchCreate: (...args) => { calls.push(args); return "match-id"; },
	};
	const create = handlers.get("game_create_room");
	assert.throws(() => create({userId: "owner"}, {}, {storageRead: () => []}, JSON.stringify({name: "Test", capacity: 2, arenaId: "forest_ruins"})));
	assert.throws(() => create({userId: "owner"}, {}, nk, JSON.stringify({name: "Test", capacity: 5, arenaId: "forest_ruins"})));
	const result = JSON.parse(create(
		{userId: "owner"}, {}, nk,
		JSON.stringify({name: "Night Match", capacity: 4, arenaId: "crystal_crypt", private: true})
	));
	assert.equal(result.matchId, "match-id");
	assert.deepEqual(JSON.parse(JSON.stringify(calls[0])), ["arena_fighter_match", {
		ownerId: "owner", roomName: "Night Match", capacity: 4, arenaId: "crystal_crypt", private: true,
	}]);
});

test("room listing exposes only open public lobbies for registered profiles", () => {
	const {handlers} = createHarness();
	const prefix = "arena-fighter:";
	const nk = {
		storageRead: () => [{value: {birthDate: "2001-09-24"}}],
		matchList: () => [
			{matchId: "public-id", size: 1, label: prefix + JSON.stringify({name: "Public", phase: "lobby", capacity: 2, arena: "forest_ruins", private: false})},
			{matchId: "private-id", size: 1, label: prefix + JSON.stringify({name: "Private", phase: "lobby", capacity: 2, arena: "forest_ruins", private: true})},
			{matchId: "playing-id", size: 2, label: prefix + JSON.stringify({name: "Playing", phase: "playing", capacity: 2, arena: "forest_ruins", private: false})},
		],
	};
	const list = handlers.get("game_list_rooms");
	assert.throws(() => list({userId: "unregistered"}, {}, {storageRead: () => []}, "{}"));
	const result = JSON.parse(list({userId: "registered"}, {}, nk, "{}"));
	assert.deepEqual(JSON.parse(JSON.stringify(result.rooms)), [{
		matchId: "public-id", name: "Public", phase: "lobby", capacity: 2, players: 1, arenaId: "forest_ruins",
	}]);
	const filtered = JSON.parse(list({userId: "registered"}, {}, nk, JSON.stringify({capacity: 2, arenaId: "forest_ruins"})));
	assert.equal(filtered.rooms.length, 1);
	assert.throws(() => list({userId: "registered"}, {}, nk, JSON.stringify({arenaId: "missing"})));
});

test("friend invitations require an accepted friend and notify the recipient", () => {
	const {handlers} = createHarness();
	const notifications = [];
	const nk = {
		friendsList: () => ({friends: [{user: {userId: "friend-id"}, state: 0}]}),
		matchSignal: (_matchId, _data) => JSON.stringify({accepted: true, roomName: "Duel", remainingLobbySeconds: 42}),
		notificationSend: (...args) => notifications.push(args),
	};
	const invite = handlers.get("game_invite_friend");
	const context = {userId: "host-id", username: "host_name"};
	const payload = JSON.stringify({matchId: "match-id", friendId: "friend-id"});
	assert.deepEqual(JSON.parse(invite(context, {}, nk, payload)), {sent: true});
	assert.equal(notifications[0][0], "friend-id");
	assert.equal(notifications[0][2].inviterName, "host_name");
	assert.equal(notifications[0][2].remainingLobbySeconds, 42);
	assert.throws(() => invite(context, {}, {
		friendsList: () => ({friends: [{user: {userId: "friend-id"}, state: 2}]}),
	}, payload));
});

test("match entry requires a completed private profile before checking room capacity", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const state = handler.matchInit({userId: "host"}, logger, {}, {
		ownerId: "host", roomName: "Invite only", capacity: 2, arenaId: "forest_ruins", private: true,
	}).state;
	const presence = {userId: "guest", sessionId: "guest-session", username: "guest", node: "node-a"};
	const unregistered = handler.matchJoinAttempt({}, logger, {storageRead: () => []}, {}, 0, state, presence);
	assert.equal(unregistered.accept, false);
	assert.match(unregistered.rejectMessage, /private profile/);
	state.invitedUserIds.guest = true;
	const registered = handler.matchJoinAttempt({}, logger, {
		storageRead: () => [{value: {birthDate: "2001-09-24"}}],
	}, {}, 0, state, presence);
	assert.equal(registered.accept, true);
});

test("lobby invitations enforce a per-room cooldown", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const presence = {userId: "host", sessionId: "host-session", username: "host", node: "node-a"};
	const state = handler.matchInit({userId: "host"}, logger, {}, {
		ownerId: "host", roomName: "Lobby", capacity: 4, arenaId: "forest_ruins", private: true,
	}).state;
	const joined = handler.matchJoin({}, logger, {}, {broadcastMessage() {}, matchLabelUpdate() {}}, 0, state, [presence]).state;
	const invite = JSON.stringify({kind: "invite", userId: "host", friendId: "friend-1"});
	const first = handler.matchSignal({userId: "host"}, logger, {}, {}, 0, joined, invite);
	assert.equal(JSON.parse(first.data).accepted, true);
	const second = handler.matchSignal({userId: "host"}, logger, {}, {}, 0, first.state, JSON.stringify({
		kind: "invite", userId: "host", friendId: "friend-2",
	}));
	assert.equal(JSON.parse(second.data).accepted, false);
});

test("match assigns random teams for four players and starts only after everyone is ready", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const ctx = {userId: "player-1"};
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const nk = {};
	let nextId = 0;
	const emitted = [];
	const dispatcher = {
		broadcastMessage: (...args) => emitted.push(args),
		matchLabelUpdate: (label) => emitted.push(["label", label]),
	};
	const initialized = handler.matchInit(ctx, logger, nk, {
		ownerId: "player-1", roomName: "Test", capacity: 4, arenaId: "forest_ruins", private: false,
	});
	let state = initialized.state;
	const presences = ["player-1", "player-2", "player-3", "player-4"].map((userId) => ({
		userId, sessionId: `session-${++nextId}`, username: userId,
	}));
	state = handler.matchJoin(ctx, logger, nk, dispatcher, 0, state, presences).state;
	const messages = presences.map((sender, index) => ({
		sender, data: new TextEncoder().encode(JSON.stringify({ready: true})).buffer, opCode: 1,
	}));
	state = handler.matchLoop(ctx, logger, nk, dispatcher, 1, state, messages).state;
	const startMessage = {
		sender: presences[0], data: new TextEncoder().encode("{}").buffer, opCode: 2,
	};
	state = handler.matchLoop(ctx, logger, nk, dispatcher, 2, state, [startMessage]).state;
	assert.equal(state.phase, "countdown");
	assert.equal(state.ownerId, "player-1");
	assert.deepEqual(Object.values(state.players).map((player) => player.team).sort(), [0, 0, 1, 1]);
	assert.ok(emitted.some((entry) => entry[0] === 102 && JSON.parse(entry[1]).kind === "countdown"));
});

test("match counts deaths and spends one respawn on each successful revival", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	const presences = ["attacker", "target"].map((userId) => ({userId, sessionId: `session-${userId}`, username: userId}));
	let state = handler.matchInit({userId: "attacker"}, logger, {}, {
		ownerId: "attacker", roomName: "Duel", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	state = handler.matchJoin({userId: "attacker"}, logger, {}, dispatcher, 0, state, presences).state;
	state.phase = "playing";
	state.players.target.x = state.players.attacker.x + 40;
	state.players.target.health = 12;
	state.players.attacker.attackRequested = "strike";
	state = handler.matchLoop({}, logger, {}, dispatcher, 1, state, []).state;
	assert.equal(state.players.target.deaths, 1);
	assert.equal(state.players.target.respawns, 2);
	assert.equal(state.players.target.health, 60);
	assert.equal(state.players.target.eliminated, false);
});

test("knockdown blocks actions and additional damage until recovery", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	const presences = ["attacker", "target"].map((userId) => ({userId, sessionId: `session-${userId}`, username: userId}));
	let state = handler.matchInit({userId: "attacker"}, logger, {}, {
		ownerId: "attacker", roomName: "Duel", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	state = handler.matchJoin({userId: "attacker"}, logger, {}, dispatcher, 0, state, presences).state;
	state.phase = "playing";
	state.players.target.x = state.players.attacker.x + 40;
	state.players.attacker.attackRequested = "strike";
	state = handler.matchLoop({}, logger, {}, dispatcher, 1, state, []).state;
	assert.equal(state.players.target.health, 48);
	assert.equal(state.players.target.knockdownTicks, 7);
	state.players.target.moveAxis = 1;
	state.players.target.attackRequested = "strike";
	state.players.attacker.attackRequested = "strike";
	const targetX = state.players.target.x;
	state = handler.matchLoop({}, logger, {}, dispatcher, 2, state, []).state;
	assert.equal(state.players.target.x, targetX);
	assert.equal(state.players.target.health, 48);
	assert.equal(state.players.attacker.health, 60);
	assert.equal(state.players.target.attackRequested, "");
});

test("host can remove a player and cancel a lobby, while leaving transfers ownership", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const presences = ["host", "guest"].map((userId) => ({
		userId, sessionId: `session-${userId}`, username: userId, node: "node-a",
	}));
	const emitted = [];
	const kicked = [];
	const dispatcher = {
		broadcastMessage: (...args) => emitted.push(args),
		matchLabelUpdate: (label) => emitted.push(["label", label]),
		matchKick: (targets) => kicked.push(...targets),
	};
	const create = () => handler.matchInit({userId: "host"}, logger, {}, {
		ownerId: "host", roomName: "Lobby", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	let state = handler.matchJoin({}, logger, {}, dispatcher, 0, create(), presences).state;
	state = handler.matchLoop({}, logger, {}, dispatcher, 1, state, [{
		sender: presences[0], opCode: 4, data: new TextEncoder().encode(JSON.stringify({userId: "guest"})).buffer,
	}]).state;
	assert.equal(kicked.length, 1);
	assert.equal(kicked[0].userId, "guest");
	assert.equal(kicked[0].node, "node-a");
	assert.equal(state.players.guest.connected, false);

	state = handler.matchLoop({}, logger, {}, dispatcher, 2, state, [{
		sender: presences[0], opCode: 5, data: new TextEncoder().encode("{}").buffer,
	}]).state;
	assert.equal(state.phase, "finished");
	assert.equal(state.finishReason, "host_cancelled");

	let transferState = handler.matchJoin({}, logger, {}, dispatcher, 0, create(), presences).state;
	transferState = handler.matchLeave({}, logger, {}, dispatcher, 1, transferState, [presences[0]]).state;
	assert.equal(transferState.ownerId, "guest");
	assert.equal(transferState.players.guest.ready, false);
	assert.ok(emitted.some((entry) => entry[0] === "label" && entry[1].includes('"phase":"lobby"')));
});

test("lobby timeout and final disconnects publish explicit finish reasons", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const state = handler.matchInit({userId: "host"}, logger, {}, {
		ownerId: "host", roomName: "Lobby", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	state.createdAtMs = Date.now() - 5 * 60 * 1000;
	const timedOut = handler.matchLoop({}, logger, {}, dispatcher, 1, state, []);
	assert.equal(timedOut, null);
	assert.equal(state.finishReason, "lobby_timeout");

	const onlyHost = handler.matchInit({userId: "host"}, logger, {}, {
		ownerId: "host", roomName: "Lobby", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	const hostPresence = {userId: "host", sessionId: "session-host", username: "host", node: "node-a"};
	const joined = handler.matchJoin({}, logger, {}, dispatcher, 0, onlyHost, [hostPresence]).state;
	const closed = handler.matchLeave({}, logger, {}, dispatcher, 1, joined, [hostPresence]).state;
	assert.equal(closed.finishReason, "empty_lobby");
});

test("time limit resolves FFA by fewest deaths and teams by fewest deaths", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	const duelPresences = ["low-deaths", "high-deaths"].map((userId) => ({
		userId, sessionId: `session-${userId}`, username: userId,
	}));
	let duel = handler.matchInit({userId: "low-deaths"}, logger, {}, {
		ownerId: "low-deaths", roomName: "Duel", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	duel = handler.matchJoin({userId: "low-deaths"}, logger, {}, dispatcher, 0, duel, duelPresences).state;
	duel.phase = "playing";
	duel.remainingTicks = 1;
	duel.players["high-deaths"].deaths = 2;
	duel = handler.matchLoop({}, logger, {}, dispatcher, 1, duel, []).state;
	assert.equal(duel.winner, "low-deaths");

	const teamPresences = ["a", "b", "c", "d"].map((userId) => ({
		userId, sessionId: `session-${userId}`, username: userId,
	}));
	let teams = handler.matchInit({userId: "a"}, logger, {}, {
		ownerId: "a", roomName: "Teams", capacity: 4, arenaId: "forest_ruins", private: false,
	}).state;
	teams = handler.matchJoin({userId: "a"}, logger, {}, dispatcher, 0, teams, teamPresences).state;
	teams.phase = "playing";
	teams.remainingTicks = 1;
	for (const player of Object.values(teams.players)) {
		player.team = player.userId === "a" || player.userId === "b" ? 0 : 1;
		player.deaths = player.team === 0 ? 1 : 0;
	}
	teams = handler.matchLoop({}, logger, {}, dispatcher, 1, teams, []).state;
	assert.equal(teams.winner, "team_1");
});

test("team score tie at time limit remains a draw", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	const presences = ["a", "b", "c", "d"].map((userId) => ({userId, sessionId: userId, username: userId}));
	let state = handler.matchInit({userId: "a"}, logger, {}, {ownerId: "a", roomName: "Teams", capacity: 4, arenaId: "forest_ruins", private: false}).state;
	state = handler.matchJoin({userId: "a"}, logger, {}, dispatcher, 0, state, presences).state;
	state.phase = "playing";
	state.remainingTicks = 1;
	for (const player of Object.values(state.players)) {
		player.team = player.userId === "a" || player.userId === "b" ? 0 : 1;
		player.deaths = 1;
		player.respawns = player.team === 0 ? 1 : 2;
	}
	state = handler.matchLoop({}, logger, {}, dispatcher, 1, state, []).state;
	assert.equal(state.winner, "draw");
});

test("arrow damage follows the submitted aim direction", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	const presences = ["attacker", "target"].map((userId) => ({userId, sessionId: `session-${userId}`, username: userId}));
	let state = handler.matchInit({userId: "attacker"}, logger, {}, {
		ownerId: "attacker", roomName: "Duel", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	state = handler.matchJoin({userId: "attacker"}, logger, {}, dispatcher, 0, state, presences).state;
	state.phase = "playing";
	state.players.target.x = state.players.attacker.x + 100;
	const fire = (sequence, aimX, aimY) => ({sender: presences[0], opCode: 3,
		data: new TextEncoder().encode(JSON.stringify({sequence, axis: 0, attack: "arrow", aimX, aimY})).buffer});
	state = handler.matchLoop({}, logger, {}, dispatcher, 1, state, [fire(1, -1, 0)]).state;
	assert.equal(state.players.target.health, 60, "an arrow aimed away must miss");
	state = handler.matchLoop({}, logger, {}, dispatcher, 15, state, [fire(2, 1, 0)]).state;
	assert.equal(state.players.target.health, 60, "the projectile must travel before reaching a distant target");
	state = handler.matchLoop({}, logger, {}, dispatcher, 16, state, []).state;
	assert.equal(state.players.target.health, 42, "an arrow aimed at the target must hit after traveling");
});


test("moving during an attack is half speed until the attack ends", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	const presences = ["attacker", "target"].map((userId) => ({userId, sessionId: `session-${userId}`, username: userId}));
	let state = handler.matchInit({userId: "attacker"}, logger, {}, {ownerId: "attacker", roomName: "Duel", capacity: 2, arenaId: "forest_ruins", private: false}).state;
	state = handler.matchJoin({userId: "attacker"}, logger, {}, dispatcher, 0, state, presences).state;
	state.phase = "playing";
	state.players.attacker.moveAxis = 1;
	state.players.attacker.attackRequested = "strike";
	const startX = state.players.attacker.x;
	state = handler.matchLoop({}, logger, {}, dispatcher, 1, state, []).state;
	assert.equal(state.players.attacker.x - startX, 12);
	const attackingX = state.players.attacker.x;
	state = handler.matchLoop({}, logger, {}, dispatcher, 2, state, []).state;
	assert.equal(state.players.attacker.x - attackingX, 12);
	const beforeRecovery = state.players.attacker.x;
	state = handler.matchLoop({}, logger, {}, dispatcher, 14, state, []).state;
	assert.equal(state.players.attacker.x - beforeRecovery, 24);
});

test("third confirmed death eliminates and finishes the duel", () => {
	const {matches} = createHarness();
	const handler = matches.get("arena_fighter_match");
	const logger = {debug() {}, info() {}, warn() {}, error() {}};
	const dispatcher = {broadcastMessage() {}, matchLabelUpdate() {}};
	const presences = ["attacker", "target"].map((userId) => ({userId, sessionId: userId, username: userId}));
	let state = handler.matchInit({userId: "attacker"}, logger, {}, {
		ownerId: "attacker", roomName: "Duel", capacity: 2, arenaId: "forest_ruins", private: false,
	}).state;
	state = handler.matchJoin({userId: "attacker"}, logger, {}, dispatcher, 0, state, presences).state;
	state.phase = "playing";
	for (let death = 1; death <= 3; death++) {
		state.players.target.x = state.players.attacker.x + 40;
		state.players.target.health = 1;
		state.players.target.invulnerableTicks = 0;
		state.players.target.knockdownTicks = 0;
		state.players.attacker.nextAttackTick = 0;
		state.players.attacker.attackRequested = "strike";
		state = handler.matchLoop({}, logger, {}, dispatcher, death * 100, state, []).state;
		assert.equal(state.players.target.deaths, death);
		assert.equal(state.players.target.respawns, 3 - death);
	}
	assert.equal(state.players.target.eliminated, true);
	assert.equal(state.phase, "finished");
	assert.equal(state.winner, "attacker");
});
