const RUNTIME_VERSION = 1;
const SERVICE_NAME = "ability-system-demo";

function rpcServerStatus(
	ctx: nkruntime.Context,
	logger: nkruntime.Logger,
	_nk: nkruntime.Nakama,
	_payload: string
): string {
	if (!ctx.userId) {
		throw new Error("Authentication is required.");
	}
	logger.debug("Server status requested by user '%s'.", ctx.userId);
	return JSON.stringify({service: SERVICE_NAME, runtimeVersion: RUNTIME_VERSION});
}

let InitModule: nkruntime.InitModule = function(
	_ctx: nkruntime.Context,
	logger: nkruntime.Logger,
	_nk: nkruntime.Nakama,
	initializer: nkruntime.Initializer
): void {
	initializer.registerRpc("demo_server_status", rpcServerStatus);
	logger.info("AbilitySystem demo Nakama runtime loaded.");
};
