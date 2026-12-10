const assert = require("node:assert/strict");
const test = require("node:test");

const baseUrl = process.env.NAKAMA_URL || "http://127.0.0.1:7350";
const serverKey = process.env.NAKAMA_SERVER_KEY || "defaultkey";
const basicAuthorization = `Basic ${Buffer.from(`${serverKey}:`).toString("base64")}`;

test("Nakama authenticates a client and loads the AbilitySystem runtime", async () => {
	const health = await fetch(`${baseUrl}/healthcheck`);
	assert.equal(health.ok, true, "Nakama health endpoint should be ready");

	const deviceId = `ability-demo-ci-${process.env.GITHUB_RUN_ID || Date.now()}`;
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
	assert.deepEqual(await statusResponse.json(), {service: "ability-system-demo", runtimeVersion: 1});
});
