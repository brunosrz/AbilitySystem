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
		"demo_server_status",
		"demo_register_profile",
		"demo_create_room",
		"demo_list_rooms",
		"demo_invite_friend",
	]);
	assert.deepEqual([...matches.keys()], ["ability_system_demo_match"]);
	assert.throws(() => handlers.get("demo_server_status")({userId: ""}, {}, {}, "{}"));
	const result = JSON.parse(handlers.get("demo_server_status")({userId: "test-user"}, {debug() {}}, {}, "{}"));
	assert.deepEqual(result, {service: "ability-system-demo", runtimeVersion: 2});
});

test("profile registration validates the date and stores it privately", () => {
	const {handlers} = createHarness();
	const writes = [];
	const nk = {storageWrite: (items) => writes.push(...items)};
	const context = {userId: "test-user", username: "test_user"};
	const register = handlers.get("demo_register_profile");
	assert.throws(() => register(context, {}, nk, JSON.stringify({birthDate: "2035-01-01"})));
	const result = JSON.parse(register(context, {}, nk, JSON.stringify({birthDate: "2001-09-24"})));
	assert.deepEqual(result, {registered: true});
	assert.equal(writes.length, 1);
	assert.deepEqual(JSON.parse(JSON.stringify(writes[0].value)), {birthDate: "2001-09-24"});
	assert.equal(writes[0].permissionRead, 0);
	assert.equal(writes[0].permissionWrite, 0);
});

test("room creation validates capacity and creates the requested authoritative match", () => {
	const {handlers} = createHarness();
	const calls = [];
	const nk = {
		storageRead: () => [{value: {birthDate: "2001-09-24"}}],
		matchCreate: (...args) => { calls.push(args); return "match-id"; },
	};
	const create = handlers.get("demo_create_room");
	assert.throws(() => create({userId: "owner"}, {}, {storageRead: () => []}, JSON.stringify({name: "Test", capacity: 2, arenaId: "forest_ruins"})));
	assert.throws(() => create({userId: "owner"}, {}, nk, JSON.stringify({name: "Test", capacity: 5, arenaId: "forest_ruins"})));
	const result = JSON.parse(create(
		{userId: "owner"}, {}, nk,
		JSON.stringify({name: "Night Match", capacity: 4, arenaId: "crystal_crypt", private: true})
	));
	assert.equal(result.matchId, "match-id");
	assert.deepEqual(JSON.parse(JSON.stringify(calls[0])), ["ability_system_demo_match", {
		ownerId: "owner", roomName: "Night Match", capacity: 4, arenaId: "crystal_crypt", private: true,
	}]);
});

test("room listing exposes only open public lobbies for registered profiles", () => {
	const {handlers} = createHarness();
	const prefix = "ability-system-demo:";
	const nk = {
		storageRead: () => [{value: {birthDate: "2001-09-24"}}],
		matchList: () => [
			{matchId: "public-id", size: 1, label: prefix + JSON.stringify({name: "Public", phase: "lobby", capacity: 2, arena: "forest_ruins", private: false})},
			{matchId: "private-id", size: 1, label: prefix + JSON.stringify({name: "Private", phase: "lobby", capacity: 2, arena: "forest_ruins", private: true})},
			{matchId: "playing-id", size: 2, label: prefix + JSON.stringify({name: "Playing", phase: "playing", capacity: 2, arena: "forest_ruins", private: false})},
		],
	};
	const list = handlers.get("demo_list_rooms");
	assert.throws(() => list({userId: "unregistered"}, {}, {storageRead: () => []}, "{}"));
	const result = JSON.parse(list({userId: "registered"}, {}, nk, "{}"));
	assert.deepEqual(JSON.parse(JSON.stringify(result.rooms)), [{
		matchId: "public-id", name: "Public", phase: "lobby", capacity: 2, players: 1, arenaId: "forest_ruins",
	}]);
});

test("friend invitations require an accepted friend and notify the recipient", () => {
	const {handlers} = createHarness();
	const notifications = [];
	const nk = {
		friendsList: () => ({friends: [{user: {userId: "friend-id"}, state: 0}]}),
		matchSignal: (_matchId, _data) => JSON.stringify({accepted: true, roomName: "Duel"}),
		notificationSend: (...args) => notifications.push(args),
	};
	const invite = handlers.get("demo_invite_friend");
	const context = {userId: "host-id"};
	const payload = JSON.stringify({matchId: "match-id", friendId: "friend-id"});
	assert.deepEqual(JSON.parse(invite(context, {}, nk, payload)), {sent: true});
	assert.equal(notifications[0][0], "friend-id");
	assert.throws(() => invite(context, {}, {
		friendsList: () => ({friends: [{user: {userId: "friend-id"}, state: 2}]}),
	}, payload));
});

test("match assigns random teams for four players and starts only after everyone is ready", () => {
	const {matches} = createHarness();
	const handler = matches.get("ability_system_demo_match");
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
	assert.deepEqual(Object.values(state.players).map((player) => player.team).sort(), [0, 0, 1, 1]);
	assert.ok(emitted.some((entry) => entry[0] === 102 && JSON.parse(entry[1]).kind === "countdown"));
});
