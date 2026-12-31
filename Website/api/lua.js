// Walver Hub Lua proxy (Vercel serverless function)
// Serves the LATEST lua files from the GitHub main branch, so every
// execution always runs the newest version the moment it is merged.
const REPO = "aaravgyt782013-netizen/Walver-Hub";
const BRANCH = "refs/heads/main";

const ALLOWED = {
	"main.luau": "main.luau",
	// v3.15.4: the single-file build — every module inlined, so nothing else can fail to load
	"WalverHub.bundle.luau": "WalverHub.bundle.luau",
	"Games/BloxFruits.luau": "Games/BloxFruits.luau",
	"Library/main.luau": "Library/main.luau",
	"Library/H7B.luau": "Library/H7B.luau",
	"Library/Hit.luau": "Library/Hit.luau",
	"Library/Survival.luau": "Library/Survival.luau",
	"Library/Utils/Icons.lua": "Library/Utils/Icons.lua",
	"Utils/BloxFruits/Codes.json": "Utils/BloxFruits/Codes.json",
	"Utils/BloxFruits/GameModules/Quests.lua": "Utils/BloxFruits/GameModules/Quests.lua",
	"Utils/BloxFruits/GameModules/GuideModule.lua": "Utils/BloxFruits/GameModules/GuideModule.lua"
};

// v3.15.2: every upstream read is time-boxed. A hanging fetch used to keep the request open until
// the platform killed it, and the executor's HttpGet waited the whole time before the hub could
// even start. Two attempts (fresh, then the CDN copy) and then we fail fast with a comment body.
const TIMEOUT_MS = 10000;

// v3.15.6: a failure used to be a Lua COMMENT, and `loadstring("-- upstream timeout")()` is a valid
// empty chunk — the script ran, did nothing and printed nothing ("nothing happens when I execute
// that"). A failure now returns real Lua that retries GitHub from the client and, if that also
// fails, raises a visible error instead of silently doing nothing.
function fallbackBody(path, reason) {
	const url = "https://raw.githubusercontent.com/" + REPO + "/" + BRANCH + "/" + path;
	return [
		"-- [Walver Hub] website proxy could not reach GitHub: " + reason,
		"local url = \"" + url + "?t=\" .. tostring(math.floor(tick() * 1000))",
		"local ok, src = pcall(function() return game:HttpGet(url) end)",
		"if ok and type(src) == \"string\" and #src > 200 then",
		"\tlocal chunk, err = loadstring(src)",
		"\tif type(chunk) == \"function\" then return chunk(...) end",
		"\terror(\"[Walver Hub] the GitHub copy did not compile: \" .. tostring(err))",
		"end",
		"error(\"[Walver Hub] could not download " + path + " — the site proxy failed (" + reason
			+ ") and GitHub is unreachable. Run it again in a few seconds.\")",
	].join("\n");
}

async function fetchOnce(url, ms) {
	const controller = new AbortController();
	const timer = setTimeout(() => controller.abort(), ms);
	try {
		const response = await fetch(url, {
			headers: { "Cache-Control": "no-cache", "Pragma": "no-cache" },
			signal: controller.signal,
		});
		if (!response.ok) return null;
		return await response.text();
	} catch (error) {
		return null;
	} finally {
		clearTimeout(timer);
	}
}

async function fetchSource(path) {
	const fresh = "https://raw.githubusercontent.com/" + REPO + "/" + BRANCH + "/" + path
		+ "?t=" + Date.now();
	const body = await fetchOnce(fresh, TIMEOUT_MS);
	if (body !== null) return body;
	// second chance: the plain URL, which GitHub serves from its own CDN (fast, possibly seconds old)
	return await fetchOnce("https://raw.githubusercontent.com/" + REPO + "/" + BRANCH + "/" + path, TIMEOUT_MS);
}

module.exports = async (req, res) => {
	try {
		const query = req.query || {};
		const file = String(query.file || "main.luau");
		const path = ALLOWED[file];

		if (!path) {
			res.statusCode = 404;
			res.setHeader("Content-Type", "text/plain; charset=utf-8");
			res.setHeader("Cache-Control", "no-store");
			res.end("error(\"[Walver Hub] unknown file: " + file.replace(/[\\"]/g, "") + "\")");
			return;
		}

		// The timestamp query makes GitHub's CDN fetch the current file instead of
		// a copy it cached earlier, so a merge is live on the very next execute.
		const body = await fetchSource(path);

		if (body === null) {
			// 200 + working Lua: the client retries GitHub itself, and errors loudly if it cannot.
			res.statusCode = 200;
			res.setHeader("Content-Type", "text/plain; charset=utf-8");
			res.setHeader("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0");
			res.end(fallbackBody(path, "upstream timed out"));
			return;
		}
		res.statusCode = 200;
		res.setHeader("Content-Type", "text/plain; charset=utf-8");
		res.setHeader("Access-Control-Allow-Origin", "*");
		// No CDN or browser caching: every execute gets the newest version.
		res.setHeader("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0");
		res.setHeader("Pragma", "no-cache");
		res.end(body);
	} catch (error) {
		const reason = error && error.message ? error.message : String(error);
		res.statusCode = 200;
		res.setHeader("Content-Type", "text/plain; charset=utf-8");
		res.setHeader("Cache-Control", "no-store");
		res.end(fallbackBody(String((req.query && req.query.file) || "main.luau"), reason.replace(/[\r\n"]/g, " ")));
	}
};
