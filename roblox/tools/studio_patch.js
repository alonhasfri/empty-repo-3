// studio_patch.js (batch 2): when the Rojo plugin can't connect but Studio already holds the code of a known
// commit, this turns `git diff <base> -- <files>` into a small Luau snippet that applies the same changes to the
// scripts open in Studio (find the old block, put the new block in its place). Run the output with Studio MCP
// execute_luau (Edit datamodel). It reports "ok" / "NOT FOUND" per change, so a mismatch is never silent.
//   node roblox/tools/studio_patch.js <base-commit> roblox/src/.../UI.lua [more files...]
const { execSync } = require("child_process");
const path = require("path");

const base = process.argv[2];
const files = process.argv.slice(3);
const SRC = path.join(__dirname, "..", "src");
const lq = (t) => {
	let eq = "=";
	while (t.includes("]" + eq + "]") || t.endsWith("]" + eq.slice(1))) eq += "=";
	return "[" + eq + "[\n" + t + "]" + eq + "]";
};
const out = ["local results = {}"];
out.push("local function find(parts)\n\tlocal node = game:GetService(parts[1])\n\tfor i = 2, #parts do\n\t\tnode = node and node:FindFirstChild(parts[i])\n\tend\n\treturn node\nend");
for (const f of files) {
	const rel = path.relative(SRC, path.resolve(f)).split(path.sep);
	const name = rel[rel.length - 1].replace(/\.(server|client)\.lua$/, "").replace(/\.lua$/, "");
	const parts = rel.slice(0, -1).concat([name]);
	const diff = execSync(`git diff -U3 ${base} -- "${f}"`, { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 }).replace(/\r/g, "");
	const hunks = [];
	let cur = null;
	for (const line of diff.split("\n")) {
		if (line.startsWith("@@")) {
			cur = { old: [], neu: [] };
			hunks.push(cur);
		} else if (cur && (line.startsWith(" ") || line === "")) {
			if (line === "" ) continue;
			cur.old.push(line.slice(1));
			cur.neu.push(line.slice(1));
		} else if (cur && line.startsWith("-") && !line.startsWith("---")) {
			cur.old.push(line.slice(1));
		} else if (cur && line.startsWith("+") && !line.startsWith("+++")) {
			cur.neu.push(line.slice(1));
		}
	}
	out.push(`do\n\tlocal s = find(${JSON.stringify(parts).replace(/^\[/, "{").replace(/\]$/, "}")})\n\tif not (s and s:IsA("LuaSourceContainer")) then\n\t\ttable.insert(results, "MISSING ${parts.join(".")}")\n\telse\n\t\tlocal src = string.gsub(s.Source, "\\r\\n", "\\n")\n\t\tlocal n = 0`);
	hunks.forEach((h, i) => {
		const o = h.old.join("\n"), n = h.neu.join("\n");
		out.push(`\t\tdo\n\t\t\tlocal old, new = ${lq(o)}, ${lq(n)}\n\t\t\tlocal a, b = string.find(src, old, 1, true)\n\t\t\tif a then\n\t\t\t\tsrc = string.sub(src, 1, a - 1) .. new .. string.sub(src, b + 1)\n\t\t\t\tn += 1\n\t\t\telse\n\t\t\t\ttable.insert(results, "NOT FOUND ${parts.join(".")} change ${i + 1}")\n\t\t\tend\n\t\tend`);
	});
	out.push(`\t\ts.Source = src\n\t\ttable.insert(results, "${parts.join(".")}: " .. n .. "/${hunks.length} changes")\n\tend\nend`);
}
out.push('return table.concat(results, "\\n")');
process.stdout.write(out.join("\n"));
