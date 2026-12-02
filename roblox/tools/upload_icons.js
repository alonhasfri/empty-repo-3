// batch 2 #7: uploads the white icon set (tools/png_white/*.png) to Roblox as Decals owned by the game's
// group, and writes the image ids to tools/png_white/ids.json (key -> image asset id).
// Uses the ROBLOX_API_KEY user environment variable (never printed). Roblox moderates every upload.
//   node roblox/tools/upload_icons.js            (all icons not in ids.json yet)
//   node roblox/tools/upload_icons.js shop map   (just these)
const fs = require("fs");
const path = require("path");

const GROUP_ID = "952453661"; // owner of the game (universe 10778517901)
// which set: ICON_SET=png_color (colourful, user pick Dec 2) or png_white
const DIR = path.join(__dirname, process.env.ICON_SET || "png_white");
const IDS = path.join(DIR, "ids.json");
const KEY = process.env.ROBLOX_API_KEY;
if (!KEY) {
	console.error("ROBLOX_API_KEY is not set");
	process.exit(1);
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function api(url, opts = {}) {
	for (let attempt = 1; attempt <= 5; attempt++) {
		const res = await fetch(url, { ...opts, headers: { "x-api-key": KEY, ...(opts.headers || {}) } });
		if (res.status === 429 || res.status >= 500) {
			await sleep(2000 * attempt);
			continue;
		}
		const text = await res.text();
		let body;
		try {
			body = JSON.parse(text);
		} catch {
			body = { raw: text.slice(0, 300) };
		}
		return { status: res.status, body };
	}
	return { status: 0, body: { error: "gave up after retries" } };
}

async function upload(key) {
	const form = new FormData();
	form.append("request", JSON.stringify({
		assetType: "Decal",
		displayName: "Brain icon " + key + (process.env.ICON_SET === "png_color" ? " (colour)" : ""),
		description: "Lose a Brain Cell / Gain a Brain Cell app icon (white set)",
		creationContext: { creator: { groupId: GROUP_ID } },
	}));
	form.append("fileContent", new Blob([fs.readFileSync(path.join(DIR, key + ".png"))], { type: "image/png" }), key + ".png");
	const r = await api("https://apis.roblox.com/assets/v1/assets", { method: "POST", body: form });
	if (r.status !== 200) {
		return { error: "upload " + r.status + " " + JSON.stringify(r.body).slice(0, 200) };
	}
	const opPath = r.body.path; // operations/<id>
	for (let i = 0; i < 30; i++) {
		await sleep(1500);
		const op = await api("https://apis.roblox.com/assets/v1/" + opPath);
		if (op.body && op.body.done) {
			const resp = op.body.response || {};
			return { decal: resp.assetId, moderation: resp.moderationResult && resp.moderationResult.moderationState };
		}
	}
	return { error: "operation did not finish" };
}

(async () => {
	const ids = fs.existsSync(IDS) ? JSON.parse(fs.readFileSync(IDS, "utf8")) : {};
	const want = process.argv.slice(2);
	const keys = fs.readdirSync(DIR).filter((f) => f.endsWith(".png")).map((f) => f.slice(0, -4))
		.filter((k) => (want.length ? want.includes(k) : !ids[k]));
	for (const key of keys) {
		const r = await upload(key);
		if (r.error) {
			console.log(key, "FAILED", r.error);
			continue;
		}
		// the image id inside the decal is read in Studio afterwards (InsertService), see batch 2 notes
		ids[key] = { decal: r.decal, moderation: r.moderation };
		fs.writeFileSync(IDS, JSON.stringify(ids, null, "\t"));
		console.log(key, "decal", r.decal, r.moderation || "");
		await sleep(400);
	}
	console.log("done:", Object.keys(ids).length, "icons in ids.json");
})();
