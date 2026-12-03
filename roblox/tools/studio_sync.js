// studio_sync.js (batch 2): when the Rojo plugin can't connect, this prints a Luau snippet that writes the given
// source files straight into the open Studio place (same paths as default.project.json: src/<Service>/... ->
// game.<Service>....). Paste/run the output with Studio MCP execute_luau (Edit datamodel). Files stay the source
// of truth; this only copies them in. Usage:
//   node roblox/tools/studio_sync.js roblox/src/StarterPlayer/StarterPlayerScripts/Client/UI.lua [more files...]
const fs = require("fs");
const path = require("path");

const SRC = path.join(__dirname, "..", "src");
const out = [];
out.push("local results = {}");
out.push("local function find(parts)\n\tlocal node = game:GetService(parts[1])\n\tfor i = 2, #parts do\n\t\tnode = node and node:FindFirstChild(parts[i])\n\tend\n\treturn node\nend");
for (const f of process.argv.slice(2)) {
	const abs = path.resolve(f);
	const rel = path.relative(SRC, abs).split(path.sep);
	let name = rel[rel.length - 1].replace(/\.(server|client)\.lua$/, "").replace(/\.lua$/, "");
	const parts = rel.slice(0, -1).concat([name]);
	let text = fs.readFileSync(abs, "utf8").replace(/\r\n/g, "\n");
	let eq = "=";
	while (text.includes("]" + eq + "]")) eq += "=";
	out.push(`do\n\tlocal s = find(${JSON.stringify(parts).replace(/^\[/, "{").replace(/\]$/, "}")})\n\tif s and s:IsA("LuaSourceContainer") then\n\t\ts.Source = [${eq}[${text}]${eq}]\n\t\ttable.insert(results, "ok ${parts.join(".")}")\n\telse\n\t\ttable.insert(results, "MISSING ${parts.join(".")}")\n\tend\nend`);
}
out.push('return table.concat(results, "\\n")');
process.stdout.write(out.join("\n"));
