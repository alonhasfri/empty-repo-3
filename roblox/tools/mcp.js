// mcp.js (batch 3): a tiny Studio MCP client for chats where the Roblox_Studio MCP tools did not load.
// Usage:
//   node roblox/tools/mcp.js list                         -> list tools
//   node roblox/tools/mcp.js call <tool> '<json args>'    -> call one tool
//   node roblox/tools/mcp.js call <tool> @args.json       -> args from a file
//   node roblox/tools/mcp.js luau <Edit|Server|Client> <file.luau>   -> execute_luau with a file
// Images returned by a tool (screen_capture) are saved to $MCP_OUT (default ./mcp_out.png).
const { spawn } = require("child_process");
const fs = require("fs");
const path = require("path");

const exe = path.join(process.env.LOCALAPPDATA, "Roblox", "mcp.bat");
const child = spawn("cmd.exe", ["/c", exe], { stdio: ["pipe", "pipe", "pipe"] });
let buf = "";
const pending = new Map();
let nextId = 1;
child.stdout.on("data", (d) => {
	buf += d.toString("utf8");
	let i;
	while ((i = buf.indexOf("\n")) >= 0) {
		const line = buf.slice(0, i).trim();
		buf = buf.slice(i + 1);
		if (!line) continue;
		let msg;
		try { msg = JSON.parse(line); } catch { continue; }
		if (msg.id && pending.has(msg.id)) { pending.get(msg.id)(msg); pending.delete(msg.id); }
	}
});
child.stderr.on("data", () => {});
function rpc(method, params) {
	const id = nextId++;
	child.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
	return new Promise((res) => pending.set(id, res));
}
function note(method, params) { child.stdin.write(JSON.stringify({ jsonrpc: "2.0", method, params }) + "\n"); }

(async () => {
	const timer = setTimeout(() => { console.error("TIMEOUT"); process.exit(2); }, Number(process.env.MCP_TIMEOUT || 180000));
	await rpc("initialize", { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "batch3", version: "1" } });
	note("notifications/initialized", {});
	const [mode, a, b, c] = process.argv.slice(2);
	let r;
	const saveImages = (r, out) => {
		if (r.error) console.log("ERROR", JSON.stringify(r.error));
		for (const item of (r.result && r.result.content) || []) {
			if (item.type === "text") console.log(item.text.slice(0, 2000));
			else if (item.type === "image") { fs.writeFileSync(out || "mcp_out.png", Buffer.from(item.data, "base64")); console.log("IMAGE ->", out); }
		}
	};
	if (mode === "seq") {
		// seq <steps.json>: [{ tool, args, out, luau: {dm, file}, sleep }] run in one session with exact timing
		let n = 0;
		for (const st of JSON.parse(fs.readFileSync(a, "utf8"))) {
			if (st.sleep) await new Promise((r) => setTimeout(r, st.sleep * 1000));
			let tool = st.tool, args = st.args || {};
			if (st.luau) { tool = "execute_luau"; args = { datamodel_type: st.luau.dm, code: fs.readFileSync(st.luau.file, "utf8") }; }
			if (st.shot) { tool = "screen_capture"; args = { capture_id: "B3_" + Date.now() + "_" + n++ }; }
			if (!tool) continue;
			if (process.env.MCP_STUDIO && !args.studio_id) args.studio_id = process.env.MCP_STUDIO;
			// the Studio link sometimes drops for a few seconds: wait and try again
			let res;
			for (let tries = 0; tries < 12; tries++) {
				res = await rpc("tools/call", { name: tool, arguments: args });
				const txt = JSON.stringify((res.result && res.result.content) || "");
				if (!txt.includes("No Roblox Studio instances are connected")) break;
				await new Promise((r) => setTimeout(r, 10000));
			}
			saveImages(res, st.shot || st.out);
		}
	} else if (mode === "list") {
		r = await rpc("tools/list", {});
		for (const t of r.result.tools) console.log(t.name, "-", JSON.stringify(t.inputSchema.properties || {}));
	} else {
		let tool = mode === "shot" ? "screen_capture" : a, args;
		if (mode === "shot") process.env.MCP_OUT = a;
		if (mode === "luau") {
			tool = "execute_luau";
			args = { datamodel_type: a, code: fs.readFileSync(b, "utf8") };
			if (process.env.MCP_STUDIO) args.studio_id = process.env.MCP_STUDIO;
		} else {
			args = mode === "shot" ? { capture_id: "B3_" + Date.now() } : b ? (b.startsWith("@") ? JSON.parse(fs.readFileSync(b.slice(1), "utf8")) : JSON.parse(b)) : {};
		}
		if (process.env.MCP_STUDIO && tool !== "list_roblox_studios" && !args.studio_id) args.studio_id = process.env.MCP_STUDIO;
		r = await rpc("tools/call", { name: tool, arguments: args });
		if (r.error) console.log("ERROR", JSON.stringify(r.error));
		for (const item of (r.result && r.result.content) || []) {
			if (item.type === "text") console.log(item.text);
			else if (item.type === "image") {
				const out = process.env.MCP_OUT || "mcp_out.png";
				fs.writeFileSync(out, Buffer.from(item.data, "base64"));
				console.log("IMAGE ->", out);
			}
		}
	}
	clearTimeout(timer);
	child.kill();
	process.exit(0);
})();
