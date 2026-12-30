// Walver Hub Lua proxy (Vercel serverless function)
// Serves the LATEST lua files from the GitHub main branch, so every
// execution always runs the newest version the moment it is merged.
const REPO = "aaravgyt782013-netizen/Walver-Hub";
const BRANCH = "refs/heads/main";

const ALLOWED = {
	"main.luau": "main.luau",
	"Games/BloxFruits.luau": "Games/BloxFruits.luau",
	"Library/main.luau": "Library/main.luau",
	"Library/H7B.luau": "Library/H7B.luau",
	"Library/Hit.luau": "Library/Hit.luau",
	"Library/Survival.luau": "Library/Survival.luau",
	"Library/Scan.luau": "Library/Scan.luau",
	"Library/Utils/Icons.lua": "Library/Utils/Icons.lua",
	"Utils/BloxFruits/Codes.json": "Utils/BloxFruits/Codes.json",
	"Utils/BloxFruits/GameModules/Quests.lua": "Utils/BloxFruits/GameModules/Quests.lua",
	"Utils/BloxFruits/GameModules/GuideModule.lua": "Utils/BloxFruits/GameModules/GuideModule.lua"
};

module.exports = async (req, res) => {
	try {
		const query = req.query || {};
		const file = String(query.file || "main.luau");
		const path = ALLOWED[file];

		if (!path) {
			res.statusCode = 404;
			res.setHeader("Content-Type", "text/plain; charset=utf-8");
			res.end("-- [Walver Hub] Unknown file: " + file);
			return;
		}

		// The timestamp query makes GitHub's CDN fetch the current file instead of
		// a copy it cached earlier, so a merge is live on the very next execute.
		const upstream = "https://raw.githubusercontent.com/" + REPO + "/" + BRANCH + "/" + path + "?t=" + Date.now();
		const response = await fetch(upstream, { headers: { "Cache-Control": "no-cache", "Pragma": "no-cache" } });

		if (!response.ok) {
			res.statusCode = 502;
			res.setHeader("Content-Type", "text/plain; charset=utf-8");
			res.end("-- [Walver Hub] Upstream error " + response.status + " for " + path);
			return;
		}

		const body = await response.text();
		res.statusCode = 200;
		res.setHeader("Content-Type", "text/plain; charset=utf-8");
		res.setHeader("Access-Control-Allow-Origin", "*");
		// No CDN or browser caching: every execute gets the newest version.
		res.setHeader("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0");
		res.setHeader("Pragma", "no-cache");
		res.end(body);
	} catch (error) {
		res.statusCode = 502;
		res.setHeader("Content-Type", "text/plain; charset=utf-8");
		res.end("-- [Walver Hub] Proxy error: " + (error && error.message ? error.message : String(error)));
	}
};
