const RUNTIME_VERSION = 2;
const SERVICE_NAME = "arena-fighter";
const MATCH_NAME = "arena_fighter_match";
const MATCH_LABEL_PREFIX = "arena-fighter:";
const PROFILE_COLLECTION = "player_profiles";
const PROFILE_KEY = "registration";
const PROFILE_ATTEMPTS_KEY = "registration_attempts";
const SNAPSHOT_COLLECTION = "persistent_snapshots";
const TICK_RATE = 10;
const MAX_HEALTH = 60;
const ATTACK_RULES: {[key: string]: {damage: number; cost: number; range: number; knockdownTicks: number; cooldownTicks: number; durationTicks: number}} = {
	strike: {damage: 12, cost: 12, range: 90, knockdownTicks: 7, cooldownTicks: 9, durationTicks: 13},
	arrow: {damage: 18, cost: 25, range: 420, knockdownTicks: 8, cooldownTicks: 10, durationTicks: 14},
};
const MATCH_TICKS = 10 * 60 * TICK_RATE;
const COUNTDOWN_TICKS = 3 * TICK_RATE;
const REGISTRATION_WINDOW_MS = 15 * 60 * 1000;
const REGISTRATION_MAX_ATTEMPTS = 5;
const INVITE_COOLDOWN_MS = 10 * 1000;
const OP_READY = 1;
const OP_START = 2;
const OP_INPUT = 3;
const OP_KICK = 4;
const OP_CANCEL = 5;
const OP_STATE = 101;
const OP_NOTICE = 102;
const OP_INVITE = 103;
const MAX_USERNAME_LENGTH = 24;
const MAX_ROOM_NAME_LENGTH = 28;
const USERNAME_PATTERN = /^[A-Za-z0-9_]{3,24}$/;

type Phase = "lobby" | "countdown" | "playing" | "finished";

type PlayerState = {
	userId: string;
	sessionId: string;
	node: string;
	username: string;
	ready: boolean;
	connected: boolean;
	team: number;
	x: number;
	y: number;
	velocityX: number;
	velocityY: number;
	health: number;
	stamina: number;
	staminaRegenDelayTicks: number;
	deaths: number;
	respawns: number;
	eliminated: boolean;
	grounded: boolean;
	invulnerableTicks: number;
	knockdownTicks: number;
	nextAttackTick: number;
	attackUntilTick: number;
	nextDashTick: number;
	dashUntilTick: number;
	dashDirection: number;
	lastInputSequence: number;
	lastAttackTick: number;
	moveAxis: number;
	sprintRequested: boolean;
	jumpRequested: boolean;
	dashRequested: boolean;
	attackRequested: string;
	aimX: number;
	aimY: number;
};

type Projectile = {id: number; ownerId: string; x: number; y: number; dx: number; dy: number; remaining: number};

type MatchState = {
	ownerId: string;
	roomName: string;
	capacity: number;
	arenaId: string;
	private: boolean;
	phase: Phase;
	createdAtMs: number;
	phaseTicks: number;
	remainingTicks: number;
	players: {[userId: string]: PlayerState};
	projectiles: Projectile[];
	nextProjectileId: number;
	invitedUserIds: {[userId: string]: boolean};
	lastInviteAtMs: number;
	winner: string;
	finishReason: string;
};

const ROOM_NAME_PATTERN = /^[A-Za-z0-9 _-]{1,28}$/;
const ARENA_IDS = ["forest_ruins", "lantern_harbor", "volcanic_forge", "hanging_garden", "crystal_crypt"];
const ARENA_PLATFORMS: {[arenaId: string]: Array<{left: number; right: number; height: number}>} = {
	forest_ruins: [{left: 300, right: 500, height: -150}, {left: 780, right: 980, height: -205}],
	lantern_harbor: [{left: 100, right: 310, height: -190}, {left: 650, right: 870, height: -135}],
	volcanic_forge: [{left: 380, right: 560, height: -125}, {left: 720, right: 910, height: -240}],
	hanging_garden: [{left: 180, right: 420, height: -220}, {left: 840, right: 1080, height: -180}],
	crystal_crypt: [{left: 290, right: 500, height: -175}, {left: 720, right: 970, height: -245}],
};

function requireUser(ctx: nkruntime.Context): string {
	if (!ctx.userId) {
		throw new Error("Authentication is required.");
	}
	return ctx.userId;
}

function requireRegisteredProfile(nk: nkruntime.Nakama, userId: string): void {
	const records = nk.storageRead([{collection: PROFILE_COLLECTION, key: PROFILE_KEY, userId}]);
	if (records.length === 0) {
		throw new Error("Complete the private profile before joining a room.");
	}
}

function getPlayers(state: MatchState): PlayerState[] {
	const players: PlayerState[] = [];
	for (const userId in state.players) {
		if (Object.prototype.hasOwnProperty.call(state.players, userId)) {
			players.push(state.players[userId]);
		}
	}
	return players;
}

function parsePayload(payload: string): {[key: string]: any} {
	if (payload.length > 4096) {
		throw new Error("Request payload is too large.");
	}
	let value: any;
	try {
		value = JSON.parse(payload || "{}");
	} catch (_error) {
		throw new Error("Request payload must be valid JSON.");
	}
	if (!value || typeof value !== "object" || Array.isArray(value)) {
		throw new Error("Request payload must be an object.");
	}
	return value;
}

function decodeMessage(data: ArrayBuffer): string {
	const bytes = new Uint8Array(data);
	let result = "";
	for (let index = 0; index < bytes.length; index++) {
		result += String.fromCharCode(bytes[index]);
	}
	return result;
}

function matchLabel(state: MatchState): string {
	return MATCH_LABEL_PREFIX + JSON.stringify({
		name: state.roomName,
		phase: state.phase,
		capacity: state.capacity,
		arena: state.arenaId,
		private: state.private,
	});
}

function rpcServerStatus(
	ctx: nkruntime.Context,
	logger: nkruntime.Logger,
	_nk: nkruntime.Nakama,
	_payload: string
): string {
	requireUser(ctx);
	logger.debug("Server status requested.");
	return JSON.stringify({service: SERVICE_NAME, runtimeVersion: RUNTIME_VERSION});
}

function rpcRegisterProfile(
	ctx: nkruntime.Context,
	_logger: nkruntime.Logger,
	nk: nkruntime.Nakama,
	payload: string
): string {
	const userId = requireUser(ctx);
	const request = parsePayload(payload);
	if (nk.storageRead([{collection: PROFILE_COLLECTION, key: PROFILE_KEY, userId}]).length > 0) {
		throw new Error("Profile is already complete.");
	}
	const now = Date.now();
	const attemptRecords = nk.storageRead([{collection: PROFILE_COLLECTION, key: PROFILE_ATTEMPTS_KEY, userId}]);
	const previousAttempts = Array.isArray(attemptRecords[0]?.value?.timestamps) ? attemptRecords[0].value.timestamps : [];
	const attempts = previousAttempts.filter((timestamp: unknown) => typeof timestamp === "number" && now - timestamp < REGISTRATION_WINDOW_MS);
	if (attempts.length >= REGISTRATION_MAX_ATTEMPTS) {
		throw new Error("Too many profile attempts. Try again later.");
	}
	attempts.push(now);
	nk.storageWrite([{
		collection: PROFILE_COLLECTION,
		key: PROFILE_ATTEMPTS_KEY,
		userId,
		value: {timestamps: attempts},
		permissionRead: 0,
		permissionWrite: 0,
	}]);
	if (typeof ctx.username !== "string" || !USERNAME_PATTERN.test(ctx.username)) {
		throw new Error("Nickname must contain 3–24 letters, numbers, or underscores.");
	}
	const birthDate = typeof request.birthDate === "string" ? request.birthDate : "";
	if (!/^\d{4}-\d{2}-\d{2}$/.test(birthDate)) {
		throw new Error("Birth date must use YYYY-MM-DD format.");
	}
	const parsedDate = new Date(`${birthDate}T00:00:00.000Z`);
	if (isNaN(parsedDate.getTime()) || parsedDate.toISOString().slice(0, 10) !== birthDate) {
		throw new Error("Birth date is not a valid calendar date.");
	}
	if (parsedDate.getTime() > Date.now()) {
		throw new Error("Birth date cannot be in the future.");
	}
	nk.storageWrite([
		{
			collection: PROFILE_COLLECTION,
			key: PROFILE_KEY,
			userId,
			value: {birthDate},
			permissionRead: 0,
			permissionWrite: 0,
		},
	]);
	return JSON.stringify({registered: true});
}

function rpcProfileStatus(
	ctx: nkruntime.Context,
	_logger: nkruntime.Logger,
	nk: nkruntime.Nakama,
	_payload: string
): string {
	const userId = requireUser(ctx);
	const records = nk.storageRead([{collection: PROFILE_COLLECTION, key: PROFILE_KEY, userId}]);
	return JSON.stringify({registered: records.length > 0});
}

function rpcSaveSnapshot(
	ctx: nkruntime.Context,
	_logger: nkruntime.Logger,
	nk: nkruntime.Nakama,
	payload: string
): string {
	const userId = requireUser(ctx);
	requireRegisteredProfile(nk, userId);
	const request = parsePayload(payload);
	const slot = typeof request.slot === "string" ? request.slot : "";
	const snapshot = request.snapshot;
	if (!/^[a-z0-9_]{1,48}$/.test(slot) || !snapshot || typeof snapshot !== "object" || Array.isArray(snapshot)) {
		throw new Error("Snapshot slot or data is invalid.");
	}
	const snapshotJson = JSON.stringify(snapshot);
	if (snapshotJson.length > 16_384) {
		throw new Error("Snapshot exceeds the 16 KiB limit.");
	}
	nk.storageWrite([{
		collection: SNAPSHOT_COLLECTION,
		key: slot,
		userId,
		value: snapshot,
		permissionRead: 0,
		permissionWrite: 0,
	}]);
	return JSON.stringify({saved: true, slot});
}

function rpcLoadSnapshot(
	ctx: nkruntime.Context,
	_logger: nkruntime.Logger,
	nk: nkruntime.Nakama,
	payload: string
): string {
	const userId = requireUser(ctx);
	requireRegisteredProfile(nk, userId);
	const request = parsePayload(payload);
	const slot = typeof request.slot === "string" ? request.slot : "";
	if (!/^[a-z0-9_]{1,48}$/.test(slot)) {
		throw new Error("Snapshot slot is invalid.");
	}
	const records = nk.storageRead([{collection: SNAPSHOT_COLLECTION, key: slot, userId}]);
	return JSON.stringify({slot, snapshot: records.length > 0 ? records[0].value : null});
}

function rpcCreateRoom(
	ctx: nkruntime.Context,
	_logger: nkruntime.Logger,
	nk: nkruntime.Nakama,
	payload: string
): string {
	const ownerId = requireUser(ctx);
	requireRegisteredProfile(nk, ownerId);
	const request = parsePayload(payload);
	const roomName = typeof request.name === "string" ? request.name.trim() : "";
	const capacity = Number(request.capacity);
	const arenaId = typeof request.arenaId === "string" ? request.arenaId : "";
	if (!ROOM_NAME_PATTERN.test(roomName)) {
		throw new Error("Room name must be 1–28 letters, numbers, spaces, underscores, or hyphens.");
	}
	if ([2, 3, 4].indexOf(capacity) < 0) {
		throw new Error("Room capacity must be 2, 3, or 4.");
	}
	if (ARENA_IDS.indexOf(arenaId) < 0) {
		throw new Error("Arena selection is invalid.");
	}
	const isPrivate = request.private === true;
	const matchId = nk.matchCreate(MATCH_NAME, {
		ownerId,
		roomName,
		capacity,
		arenaId,
		private: isPrivate,
	});
	return JSON.stringify({matchId, roomName, capacity, arenaId, private: isPrivate});
}

function rpcListRooms(
	ctx: nkruntime.Context,
	_nkLogger: nkruntime.Logger,
	nk: nkruntime.Nakama,
	payload: string
): string {
	const userId = requireUser(ctx);
	requireRegisteredProfile(nk, userId);
	const request = parsePayload(payload);
	const capacityFilter = request.capacity == null ? null : Number(request.capacity);
	const arenaFilter = typeof request.arenaId === "string" ? request.arenaId : "";
	if (capacityFilter !== null && [2, 3, 4].indexOf(capacityFilter) < 0) {
		throw new Error("Room capacity filter must be 2, 3, or 4.");
	}
	if (arenaFilter && ARENA_IDS.indexOf(arenaFilter) < 0) {
		throw new Error("Unknown arena filter.");
	}
	const matches = nk.matchList(100, true, null, 0, 4, "");
	const rooms: Array<{matchId: string; name: string; phase: string; capacity: number; players: number; arenaId: string}> = [];
	for (const match of matches) {
		if (!match.label || match.label.indexOf(MATCH_LABEL_PREFIX) !== 0) {
			continue;
		}
		let label: any;
		try {
			label = JSON.parse(match.label.slice(MATCH_LABEL_PREFIX.length));
		} catch (_error) {
			continue;
		}
		if (
			label.phase !== "lobby" || label.private ||
			(capacityFilter !== null && label.capacity !== capacityFilter) ||
			(arenaFilter && label.arena !== arenaFilter)
		) {
			continue;
		}
		rooms.push({
			matchId: match.matchId,
			name: label.name,
			phase: label.phase,
			capacity: label.capacity,
			players: match.size,
			arenaId: label.arena,
		});
	}
	return JSON.stringify({rooms});
}

function rpcInviteFriend(
	ctx: nkruntime.Context,
	_logger: nkruntime.Logger,
	nk: nkruntime.Nakama,
	payload: string
): string {
	const userId = requireUser(ctx);
	const request = parsePayload(payload);
	const matchId = typeof request.matchId === "string" ? request.matchId : "";
	const friendId = typeof request.friendId === "string" ? request.friendId : "";
	if (!matchId || !friendId || userId === friendId) {
		throw new Error("A valid match and another user are required.");
	}
	const friendship = nk.friendsList(userId, 100, 0);
	if (!(friendship.friends || []).some((friend) => friend.user?.userId === friendId && friend.state === 0)) {
		throw new Error("Invitations are limited to accepted friends.");
	}
	const signal = nk.matchSignal(matchId, JSON.stringify({kind: "invite", userId, friendId}));
	const result = JSON.parse(signal || "{}");
	if (!result.accepted) {
		throw new Error("The lobby cannot accept this invitation.");
	}
	nk.notificationSend(
		friendId,
		"Ability System match invitation",
		{
			matchId,
			inviterId: userId,
			inviterName: ctx.username || "Player",
			roomName: result.roomName,
			remainingLobbySeconds: result.remainingLobbySeconds,
		},
		OP_INVITE,
		userId,
		true
	);
	return JSON.stringify({sent: true});
}

function newPlayer(presence: nkruntime.Presence): PlayerState {
	return {
		userId: presence.userId,
		sessionId: presence.sessionId,
		node: presence.node,
		username: presence.username.slice(0, MAX_USERNAME_LENGTH),
		ready: false,
		connected: true,
		team: -1,
		x: 100,
		y: 0,
		velocityX: 0,
		velocityY: 0,
		health: MAX_HEALTH,
		stamina: 100,
		staminaRegenDelayTicks: 0,
		deaths: 0,
		respawns: 3,
		eliminated: false,
		grounded: true,
		invulnerableTicks: 0,
		knockdownTicks: 0,
		nextAttackTick: 0,
		attackUntilTick: 0,
		nextDashTick: 0,
		dashUntilTick: 0,
		dashDirection: 1,
		lastInputSequence: -1,
		lastAttackTick: -1000,
		moveAxis: 0,
		sprintRequested: false,
		jumpRequested: false,
		dashRequested: false,
		attackRequested: "",
		aimX: 1,
		aimY: 0,
	};
}

function broadcastState(dispatcher: nkruntime.MatchDispatcher, state: MatchState): void {
	const snapshot = {
		phase: state.phase,
		finishReason: state.finishReason,
		roomName: state.roomName,
		ownerId: state.ownerId,
		capacity: state.capacity,
		arenaId: state.arenaId,
		remainingTicks: state.remainingTicks,
		countdownTicks: state.phaseTicks,
		winner: state.winner,
		players: getPlayers(state).map((player) => ({
			userId: player.userId,
			username: player.username,
			connected: player.connected,
			ready: player.ready,
			team: player.team,
			x: player.x,
			y: player.y,
			health: player.health,
			stamina: player.stamina,
			deaths: player.deaths,
			respawns: player.respawns,
			eliminated: player.eliminated,
			grounded: player.grounded,
			knockdownTicks: player.knockdownTicks,
		})),
	};
	dispatcher.broadcastMessage(OP_STATE, JSON.stringify(snapshot), null, null, false);
}

function finishMatch(
	dispatcher: nkruntime.MatchDispatcher,
	state: MatchState,
	winner: string,
	reason: string = "elimination"
): void {
	state.phase = "finished";
	state.winner = winner;
	state.finishReason = reason;
	dispatcher.matchLabelUpdate(matchLabel(state));
	dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "finished", winner}));
	broadcastState(dispatcher, state);
}

function applyAttackHit(dispatcher: nkruntime.MatchDispatcher, target: PlayerState, attackerId: string, attackKind: string): void {
	const rule = ATTACK_RULES[attackKind];
	target.health -= rule.damage;
	target.knockdownTicks = rule.knockdownTicks;
	target.attackUntilTick = 0;
	target.moveAxis = 0;
	target.attackRequested = "";
	target.jumpRequested = false;
	dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "hit", userId: target.userId, attackerId, attack: attackKind, knockdownTicks: rule.knockdownTicks}));
	if (target.health <= 0) {
		target.deaths += 1;
		target.respawns = Math.max(0, target.respawns - 1);
		if (target.respawns > 0) {
			target.health = MAX_HEALTH;
			target.knockdownTicks = 0;
			target.x = target.team === 1 ? 1120 : 160;
			target.y = 0;
			target.grounded = true;
			target.velocityY = 0;
			target.invulnerableTicks = 20;
		} else {
			target.eliminated = true;
		}
	}
}

const matchInit = function(_ctx: nkruntime.Context, _logger: nkruntime.Logger, _nk: nkruntime.Nakama, params: {[key: string]: any}) {
		const capacity = Number(params.capacity);
		if ([2, 3, 4].indexOf(capacity) < 0) {
			throw new Error("Invalid match capacity.");
		}
		const state: MatchState = {
			ownerId: String(params.ownerId || ""),
			roomName: String(params.roomName || "Room").slice(0, MAX_ROOM_NAME_LENGTH),
			capacity,
			arenaId: String(params.arenaId || ARENA_IDS[0]),
			private: params.private === true,
			phase: "lobby",
			createdAtMs: Date.now(),
			phaseTicks: 0,
			remainingTicks: MATCH_TICKS,
			players: {},
			projectiles: [],
			nextProjectileId: 1,
			invitedUserIds: {[String(params.ownerId || "")]: true},
			lastInviteAtMs: 0,
			winner: "",
			finishReason: "",
		};
		return {state, tickRate: TICK_RATE, label: matchLabel(state)};
	};

const matchJoinAttempt = function(_ctx: nkruntime.Context, _logger: nkruntime.Logger, nk: nkruntime.Nakama, _dispatcher: nkruntime.MatchDispatcher, _tick: number, state: MatchState, presence: nkruntime.Presence, _metadata: {[key: string]: any}) {
		try {
			requireRegisteredProfile(nk, presence.userId);
		} catch (_error) {
			return {state, accept: false, rejectMessage: "Complete the private profile before joining a room."};
		}
		const returning = Boolean(state.players[presence.userId]);
		const invited = Boolean(state.invitedUserIds[presence.userId]);
		const activeCount = getPlayers(state).filter((player) => player.connected).length;
		const accept = state.phase === "lobby" &&
			(returning || (!state.private || invited) && activeCount < state.capacity);
		return {state, accept, rejectMessage: accept ? undefined : "Room is full, private, or no longer accepting players."};
	};

const matchJoin = function(ctx: nkruntime.Context, _logger: nkruntime.Logger, _nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher, _tick: number, state: MatchState, presences: nkruntime.Presence[]) {
		for (const presence of presences) {
			const previous = state.players[presence.userId];
			const player = previous || newPlayer(presence);
			if (!previous) {
				const spawnIndex = Object.keys(state.players).length;
				player.x = 160 + spawnIndex * 320;
			}
			player.sessionId = presence.sessionId;
			player.node = presence.node;
			player.username = presence.username.slice(0, MAX_USERNAME_LENGTH);
			player.connected = true;
			state.players[presence.userId] = player;
		}
		if (!state.ownerId && ctx.userId) {
			state.ownerId = ctx.userId;
		}
		state.invitedUserIds[state.ownerId] = true;
		dispatcher.matchLabelUpdate(matchLabel(state));
		broadcastState(dispatcher, state);
		return {state};
	};

const matchLeave = function(_ctx: nkruntime.Context, _logger: nkruntime.Logger, _nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher, _tick: number, state: MatchState, presences: nkruntime.Presence[]) {
		for (const presence of presences) {
			const player = state.players[presence.userId];
			if (player) {
				player.connected = false;
				player.ready = false;
			}
		}
		if (state.phase === "lobby" && presences.some((presence) => presence.userId === state.ownerId)) {
			const replacement = getPlayers(state).find((player) => player.connected);
			state.ownerId = replacement?.userId || "";
			if (replacement) {
				state.invitedUserIds[replacement.userId] = true;
				getPlayers(state).forEach((player) => { player.ready = false; });
			}
			dispatcher.matchLabelUpdate(matchLabel(state));
		}
		if (state.phase === "lobby" && getPlayers(state).every((player) => !player.connected)) {
			finishMatch(dispatcher, state, "", "empty_lobby");
		}
		broadcastState(dispatcher, state);
		return {state};
	};

const matchLoop = function(_ctx: nkruntime.Context, logger: nkruntime.Logger, _nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher, tick: number, state: MatchState, messages: nkruntime.MatchMessage[]) {
		if (state.phase === "finished") {
			return null;
		}
		if (state.phase === "lobby" && Date.now() - state.createdAtMs >= 5 * 60 * 1000) {
			finishMatch(dispatcher, state, "", "lobby_timeout");
			return null;
		}
		for (const message of messages) {
			const sender = state.players[message.sender.userId];
			if (!sender || !sender.connected || message.data.byteLength > 1024) {
				continue;
			}
			let input: any;
			try {
				input = JSON.parse(decodeMessage(message.data));
			} catch (_error) {
				continue;
			}
			if (message.opCode === OP_READY && state.phase === "lobby") {
				sender.ready = input.ready === true;
			} else if (message.opCode === OP_KICK && state.phase === "lobby") {
				const targetId = typeof input.userId === "string" ? input.userId : "";
				const target = state.players[targetId];
				if (message.sender.userId !== state.ownerId || !target || !target.connected || targetId === state.ownerId) {
					continue;
				}
				dispatcher.matchKick([{
					userId: target.userId,
					sessionId: target.sessionId,
					username: target.username,
					node: target.node,
				}]);
				target.connected = false;
				target.ready = false;
				dispatcher.matchLabelUpdate(matchLabel(state));
			} else if (message.opCode === OP_CANCEL && state.phase === "lobby") {
				if (message.sender.userId !== state.ownerId) {
					continue;
				}
				finishMatch(dispatcher, state, "", "host_cancelled");
			} else if (message.opCode === OP_START && state.phase === "lobby") {
				const players = getPlayers(state).filter((player) => player.connected);
				if (message.sender.userId !== state.ownerId || players.length !== state.capacity || players.some((player) => !player.ready)) {
					continue;
				}
				if (state.capacity === 4) {
					for (let i = players.length - 1; i > 0; i--) {
						const j = Math.floor(Math.random() * (i + 1));
						[players[i], players[j]] = [players[j], players[i]];
					}
					players.forEach((player, index) => { player.team = index % 2; });
				}
				state.phase = "countdown";
				state.phaseTicks = COUNTDOWN_TICKS;
				dispatcher.matchLabelUpdate(matchLabel(state));
				dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "countdown", ticks: COUNTDOWN_TICKS}));
			} else if (message.opCode === OP_INPUT && state.phase === "playing") {
				const sequence = Number(input.sequence);
				const axis = Number(input.axis);
				if (sequence % 1 !== 0 || !isFinite(sequence) || sequence <= sender.lastInputSequence || !isFinite(axis) || axis < -1 || axis > 1) {
					continue;
				}
			sender.lastInputSequence = sequence;
			sender.moveAxis = axis;
			sender.sprintRequested = input.sprint === true;
			sender.jumpRequested = input.jump === true;
			if (input.dash === true) {
				sender.dashRequested = true;
			}
			const aimX = Number(input.aimX);
			const aimY = Number(input.aimY);
			const length = Math.hypot(aimX, aimY);
			if (isFinite(aimX) && isFinite(aimY) && isFinite(length) && length > 0.001) {
				sender.aimX = aimX / length;
				sender.aimY = aimY / length;
			}
			if (input.attack === "strike" || input.attack === "arrow") {
				sender.attackRequested = input.attack;
			}
			}
		}

		if (state.phase === "countdown") {
			state.phaseTicks -= 1;
			if (state.phaseTicks <= 0) {
				state.phase = "playing";
				state.remainingTicks = MATCH_TICKS;
				state.phaseTicks = 0;
				dispatcher.matchLabelUpdate(matchLabel(state));
				dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "started"}));
			}
		} else if (state.phase === "playing") {
			state.remainingTicks -= 1;
			const players = getPlayers(state).filter((player) => player.connected);
			for (const player of players) {
				player.knockdownTicks = Math.max(0, player.knockdownTicks - 1);
			}
			for (const player of players) {
				const incapacitated = player.eliminated || player.knockdownTicks > 0;
				const pendingRule = ATTACK_RULES[player.attackRequested];
				const startingAttack = Boolean(pendingRule && tick >= player.nextAttackTick && tick >= player.attackUntilTick && player.stamina >= pendingRule.cost);
				const attacking = tick < player.attackUntilTick || startingAttack;
				const startingDash = !incapacitated && !attacking && player.dashRequested && tick >= player.nextDashTick && player.stamina >= 20;
				player.dashRequested = false;
				if (startingDash) {
					player.stamina -= 20;
					player.staminaRegenDelayTicks = 8;
					player.nextDashTick = tick + 11;
					player.dashUntilTick = tick + 3;
					player.dashDirection = Math.abs(player.moveAxis) > 0.01 ? Math.sign(player.moveAxis) : Math.sign(player.aimX || 1);
					dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "dash", userId: player.userId, direction: player.dashDirection}));
				}
			const dashing = tick < player.dashUntilTick;
			const sprinting = !incapacitated && !attacking && !dashing && player.sprintRequested && Math.abs(player.moveAxis) > 0.01 && player.stamina > 0;
				if (!incapacitated) {
					const speedFactor = attacking ? 0.5 : sprinting ? 1.5 : 1;
					const movement = dashing ? player.dashDirection * 780 : player.moveAxis * 240 * speedFactor;
					player.x = Math.max(20, Math.min(1260, player.x + movement / TICK_RATE));
				}
				if (dashing) {
					player.staminaRegenDelayTicks = Math.max(player.staminaRegenDelayTicks, 8);
				} else if (sprinting) {
					player.stamina = Math.max(0, player.stamina - 1.8);
					player.staminaRegenDelayTicks = 8;
				} else if (player.staminaRegenDelayTicks > 0) {
					player.staminaRegenDelayTicks -= 1;
				} else {
					player.stamina = Math.min(100, player.stamina + 0.8);
				}
				if (player.grounded && player.y < 0) {
					const supported = (ARENA_PLATFORMS[state.arenaId] || []).some(
						(platform) => player.x >= platform.left && player.x <= platform.right && player.y === platform.height
					);
					if (!supported) {
						player.grounded = false;
						player.velocityY = 0;
					}
				}
				if (!incapacitated && player.jumpRequested && player.grounded) {
					player.velocityY = -870;
					player.grounded = false;
				}
				player.jumpRequested = false;
				const previousY = player.y;
				player.y = Math.min(0, player.y + player.velocityY / TICK_RATE);
				if (player.velocityY > 0) {
					for (const platform of ARENA_PLATFORMS[state.arenaId] || []) {
						if (player.x >= platform.left && player.x <= platform.right && previousY <= platform.height && player.y >= platform.height) {
							player.y = platform.height;
							player.grounded = true;
							break;
						}
					}
				}
				if (player.y === 0) {
					player.grounded = true;
				}
				player.velocityY = player.grounded ? 0 : player.velocityY + 1100 / TICK_RATE;
				player.invulnerableTicks = Math.max(0, player.invulnerableTicks - 1);
				if (incapacitated || !player.attackRequested || tick < player.nextAttackTick || tick < player.attackUntilTick) {
					player.attackRequested = "";
					continue;
				}
				const attackKind = player.attackRequested;
				player.attackRequested = "";
				const rule = ATTACK_RULES[attackKind];
				if (!rule || player.stamina < rule.cost) {
					continue;
				}
				player.stamina -= rule.cost;
				player.staminaRegenDelayTicks = 8;
				player.lastAttackTick = tick;
				player.nextAttackTick = tick + rule.cooldownTicks;
				player.attackUntilTick = tick + rule.durationTicks;
				const projectileId = attackKind === "arrow" ? state.nextProjectileId++ : 0;
				dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "attack", userId: player.userId, attack: attackKind, aimX: player.aimX, aimY: player.aimY, projectileId}));
				if (attackKind === "arrow") {
					state.projectiles.push({id: projectileId, ownerId: player.userId, x: player.x, y: player.y, dx: player.aimX, dy: player.aimY, remaining: rule.range});
					continue;
				}
				const target = players
					.filter((candidate) => candidate.userId !== player.userId && !candidate.eliminated && candidate.invulnerableTicks === 0 && candidate.knockdownTicks === 0)
					.filter((candidate) => state.capacity !== 4 || candidate.team !== player.team)
					.filter((candidate) => {
						const dx = candidate.x - player.x;
						const dy = candidate.y - player.y;
						if (attackKind === "strike") {
							return dx * player.aimX >= 0 && Math.abs(dx) <= rule.range && Math.abs(dy) <= 80;
						}
						const along = dx * player.aimX + dy * player.aimY;
						const across = Math.abs(dx * player.aimY - dy * player.aimX);
						return along >= 0 && along <= rule.range && across <= 24;
					})
					.sort((left, right) => Math.hypot(left.x - player.x, left.y - player.y) - Math.hypot(right.x - player.x, right.y - player.y))[0];
				if (target) {
					applyAttackHit(dispatcher, target, player.userId, attackKind);
				}
			}
			const survivingProjectiles: Projectile[] = [];
			for (const projectile of state.projectiles) {
				const owner = state.players[projectile.ownerId];
				const step = Math.min(650 / TICK_RATE, projectile.remaining);
				const target = players
					.filter((candidate) => owner && candidate.userId !== owner.userId && !candidate.eliminated && candidate.invulnerableTicks === 0 && candidate.knockdownTicks === 0)
					.filter((candidate) => state.capacity !== 4 || candidate.team !== owner.team)
					.map((candidate) => {
						const dx = candidate.x - projectile.x;
						const dy = candidate.y - projectile.y;
						return {candidate, along: dx * projectile.dx + dy * projectile.dy, across: Math.abs(dx * projectile.dy - dy * projectile.dx)};
					})
					.filter((hit) => hit.along >= -24 && hit.along <= step + 24 && hit.across <= 24)
					.sort((a, b) => a.along - b.along)[0];
				if (target) {
					applyAttackHit(dispatcher, target.candidate, projectile.ownerId, "arrow");
					dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "projectile_end", projectileId: projectile.id}));
				} else {
					projectile.x += projectile.dx * step;
					projectile.y += projectile.dy * step;
					projectile.remaining -= step;
					if (projectile.remaining > 0) survivingProjectiles.push(projectile);
					else dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "projectile_end", projectileId: projectile.id}));
				}
			}
			state.projectiles = survivingProjectiles;
			if (state.capacity === 4) {
				const teamLives = [0, 1].map((team) => players.filter((player) => player.team === team && !player.eliminated).reduce((total, player) => total + player.respawns + 1, 0));
				if (teamLives[0] === 0 || teamLives[1] === 0) {
					finishMatch(dispatcher, state, teamLives[0] > 0 ? "team_0" : teamLives[1] > 0 ? "team_1" : "draw");
				}
			} else {
				const standing = players.filter((player) => !player.eliminated);
				if (standing.length <= 1) {
					finishMatch(dispatcher, state, standing.length === 1 ? standing[0].userId : "draw");
				}
			}
			if (state.phase === "playing" && state.remainingTicks <= 0) {
				if (state.capacity === 4) {
					const scores = [0, 1].map((team) => {
						const members = players.filter((player) => player.team === team);
						return {
							deaths: members.reduce((sum, player) => sum + player.deaths, 0),
							respawns: members.reduce((sum, player) => sum + (player.eliminated ? 0 : player.respawns), 0),
						};
					});
					const deathDifference = scores[0].deaths - scores[1].deaths;
					const respawnDifference = scores[0].respawns - scores[1].respawns;
					const winner = deathDifference === 0
						? (respawnDifference === 0 ? "draw" : respawnDifference > 0 ? "team_0" : "team_1")
						: deathDifference < 0 ? "team_0" : "team_1";
					finishMatch(dispatcher, state, winner);
				} else {
					const scores = players.map((player) => ({player, deaths: player.deaths, respawns: player.eliminated ? 0 : player.respawns}));
					scores.sort((left, right) => left.deaths - right.deaths || right.respawns - left.respawns);
					const first = scores[0];
					const second = scores[1];
					const tied = first && second && first.deaths === second.deaths && first.respawns === second.respawns;
					finishMatch(dispatcher, state, tied || !first ? "draw" : first.player.userId);
				}
			}
		}

		if (tick % 2 === 0) {
			broadcastState(dispatcher, state);
		}
		return {state};
	};

const matchTerminate = function(_ctx: nkruntime.Context, _logger: nkruntime.Logger, _nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher, _tick: number, state: MatchState, _graceSeconds: number) {
		state.phase = "finished";
		state.finishReason = "terminated";
		dispatcher.broadcastMessage(OP_NOTICE, JSON.stringify({kind: "closed"}));
		return {state};
	};

const matchSignal = function(ctx: nkruntime.Context, _logger: nkruntime.Logger, _nk: nkruntime.Nakama, _dispatcher: nkruntime.MatchDispatcher, _tick: number, state: MatchState, data: string) {
		const request = parsePayload(data);
		if (
			request.kind !== "invite" ||
			state.phase !== "lobby" ||
				request.userId !== ctx.userId ||
			!state.players[request.userId]?.connected ||
			state.ownerId !== request.userId ||
			!request.friendId ||
			Boolean(state.players[request.friendId])
		) {
			return {state, data: JSON.stringify({accepted: false})};
		}
		if (Date.now() - state.lastInviteAtMs < INVITE_COOLDOWN_MS) {
			return {state, data: JSON.stringify({accepted: false})};
		}
		state.lastInviteAtMs = Date.now();
		state.invitedUserIds[request.friendId] = true;
		return {
			state,
			data: JSON.stringify({
				accepted: true,
				roomName: state.roomName,
				remainingLobbySeconds: Math.max(0, Math.ceil((5 * 60 * 1000 - (Date.now() - state.createdAtMs)) / 1000)),
			}),
		};
	};

const arenaMatch: nkruntime.MatchHandler<MatchState> = {
	matchInit,
	matchJoinAttempt,
	matchJoin,
	matchLeave,
	matchLoop,
	matchTerminate,
	matchSignal,
};

let InitModule: nkruntime.InitModule = function(
	_ctx: nkruntime.Context,
	logger: nkruntime.Logger,
	_nk: nkruntime.Nakama,
	initializer: nkruntime.Initializer
): void {
	initializer.registerRpc("game_server_status", rpcServerStatus);
	initializer.registerRpc("game_register_profile", rpcRegisterProfile);
	initializer.registerRpc("game_profile_status", rpcProfileStatus);
	initializer.registerRpc("game_save_snapshot", rpcSaveSnapshot);
	initializer.registerRpc("game_load_snapshot", rpcLoadSnapshot);
	initializer.registerRpc("game_create_room", rpcCreateRoom);
	initializer.registerRpc("game_list_rooms", rpcListRooms);
	initializer.registerRpc("game_invite_friend", rpcInviteFriend);
	initializer.registerMatch(MATCH_NAME, arenaMatch);
	logger.info("AbilitySystem authoritative multiplayer runtime loaded.");
};
