const assert = require("node:assert/strict");
const test = require("node:test");

const baseUrl = process.env.NAKAMA_URL || "http://127.0.0.1:7350";
const serverKey = process.env.NAKAMA_SERVER_KEY || "defaultkey";
const basicAuthorization = `Basic ${Buffer.from(`${serverKey}:`).toString("base64")}`;

test("Nakama authenticates a client and loads the AbilitySystem runtime", async () => {
	const health = await fetch(`${baseUrl}/healthcheck`);
	assert.equal(health.ok, true, "Nakama health endpoint should be ready");

	const deviceId = `ability_${(process.env.GITHUB_RUN_ID || Date.now()).toString().slice(-12)}`;
	const authResponse = await fetch(`${baseUrl}/v2/account/authenticate/device?create=true&username=${deviceId}`, {
		method: "POST",
		headers: {Authorization: basicAuthorization, "Content-Type": "application/json"},
		body: JSON.stringify({id: deviceId}),
	});
	assert.equal(authResponse.ok, true, `device authentication failed with HTTP ${authResponse.status}`);
	const session = await authResponse.json();

	const statusResponse = await fetch(`${baseUrl}/v2/rpc/demo_server_status?unwrap=true`, {
		method: "POST",
		headers: {Authorization: `Bearer ${session.token}`, "Content-Type": "application/json"},
		body: "{}",
	});
	assert.equal(statusResponse.ok, true, `runtime RPC failed with HTTP ${statusResponse.status}`);
	assert.deepEqual(await statusResponse.json(), {service: "ability-system-demo", runtimeVersion: 2});

	const profileResponse = await fetch(`${baseUrl}/v2/rpc/demo_register_profile?unwrap=true`, {
		method: "POST",
		headers: {Authorization: `Bearer ${session.token}`, "Content-Type": "application/json"},
		body: JSON.stringify({birthDate: "2000-01-01"}),
	});
	assert.equal(profileResponse.ok, true, `profile registration RPC failed with HTTP ${profileResponse.status}`);
	assert.deepEqual(await profileResponse.json(), {registered: true});
	const profileStatusResponse = await fetch(`${baseUrl}/v2/rpc/demo_profile_status?unwrap=true`, {
		method: "POST",
		headers: {Authorization: `Bearer ${session.token}`, "Content-Type": "application/json"},
		body: "{}",
	});
	assert.equal(profileStatusResponse.ok, true, `profile status RPC failed with HTTP ${profileStatusResponse.status}`);
	assert.deepEqual(await profileStatusResponse.json(), {registered: true});

	const roomResponse = await fetch(`${baseUrl}/v2/rpc/demo_create_room?unwrap=true`, {
		method: "POST",
		headers: {Authorization: `Bearer ${session.token}`, "Content-Type": "application/json"},
		body: JSON.stringify({name: "CI Room", capacity: 2, arenaId: "forest_ruins", private: false}),
	});
	assert.equal(roomResponse.ok, true, `room creation RPC failed with HTTP ${roomResponse.status}`);
	const room = await roomResponse.json();
	assert.equal(room.roomName, "CI Room");
	assert.equal(room.capacity, 2);
	assert.equal(typeof room.matchId, "string");

	const deadline = Date.now() + 10_000;
	let listedRoom = false;
	while (Date.now() < deadline) {
		const roomsResponse = await fetch(`${baseUrl}/v2/rpc/demo_list_rooms?unwrap=true`, {
			method: "POST",
			headers: {Authorization: `Bearer ${session.token}`, "Content-Type": "application/json"},
			body: "{}",
		});
		assert.equal(roomsResponse.ok, true, `room listing RPC failed with HTTP ${roomsResponse.status}`);
		const rooms = await roomsResponse.json();
		if (rooms.rooms.some((candidate) => candidate.matchId === room.matchId)) {
			listedRoom = true;
			break;
		}
		await new Promise((resolve) => setTimeout(resolve, 250));
	}
	assert.ok(listedRoom, "created lobby should appear in match listings within 10 seconds");
});
