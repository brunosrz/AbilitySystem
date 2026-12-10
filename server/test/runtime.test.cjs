const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

const runtimePath = path.join(__dirname, "..", "build", "index.js");
const runtime = fs.readFileSync(runtimePath, "utf8");

function createHarness() {
	const handlers = new Map();
	const initializer = {registerRpc: (name, handler) => handlers.set(name, handler)};
	const logger = {info() {}, warn() {}, error() {}, debug() {}};
	const sandbox = vm.createContext({console, Date, JSON, Math, isFinite});
	vm.runInContext(runtime, sandbox, {filename: runtimePath});
	sandbox.InitModule({}, logger, {}, initializer);
	return {handlers};
}

test("runtime registers only the authenticated status RPC", () => {
	const {handlers} = createHarness();
	assert.deepEqual([...handlers.keys()], ["demo_server_status"]);
	assert.throws(() => handlers.get("demo_server_status")({userId: ""}, {}, {}, "{}"));
	const result = JSON.parse(handlers.get("demo_server_status")({userId: "test-user"}, {debug() {}}, {}, "{}"));
	assert.deepEqual(result, {service: "ability-system-demo", runtimeVersion: 1});
});
