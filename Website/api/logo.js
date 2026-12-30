// Walver Hub logo proxy — serves the real PNG as binary so executors can writefile() +
// getcustomasset() it. raw.githubusercontent is blocked on some networks; this endpoint is on the
// same host as the loader, which is proven to work.
//
// v3.15.2: the upstream fetch is now TIME-BOXED and CDN-cached. Before this, a slow or hanging
// upstream left the serverless function open for the platform's whole timeout, and every client
// that called it (the hub used to call it synchronously while building its tabs) sat there waiting —
// which is exactly how a window ends up stuck at "1 tab · 0 controls".
const REPO = "aaravgyt782013-netizen/Walver-Hub";
const BRANCH = "refs/heads/main";
const PATH = "Assets/Logo.png";
const TIMEOUT_MS = 2500;

async function fetchPng(url, ms) {
	const controller = new AbortController();
	const timer = setTimeout(() => controller.abort(), ms);
	try {
		const response = await fetch(url, {
			headers: { "Cache-Control": "no-cache" },
			signal: controller.signal,
		});
		if (!response.ok) return { error: "upstream " + response.status };
		const buffer = Buffer.from(await response.arrayBuffer());
		if (buffer.length < 8 || buffer[0] !== 0x89 || buffer.toString("latin1", 1, 4) !== "PNG") {
			return { error: "upstream is not a PNG" };
		}
		return { buffer };
	} catch (error) {
		return { error: error && error.name === "AbortError" ? "timeout" : String(error) };
	} finally {
		clearTimeout(timer);
	}
}

module.exports = async (req, res) => {
	try {
		const upstream = "https://raw.githubusercontent.com/" + REPO + "/" + BRANCH + "/" + PATH
			+ "?t=" + Date.now();
		const result = await fetchPng(upstream, TIMEOUT_MS);
		if (!result.buffer) {
			// A short negative cache: a broken upstream must not be retried by every client in a
			// tight loop, and the hub only ever treats a non-PNG body as "no image".
			res.statusCode = 502;
			res.setHeader("Content-Type", "text/plain; charset=utf-8");
			res.setHeader("Cache-Control", "public, max-age=30, s-maxage=30");
			res.end("logo upstream " + result.error);
			return;
		}
		res.statusCode = 200;
		res.setHeader("Content-Type", "image/png");
		res.setHeader("Access-Control-Allow-Origin", "*");
		res.setHeader("Cache-Control", "public, max-age=600, s-maxage=600");
		res.end(result.buffer);
	} catch (error) {
		res.statusCode = 502;
		res.setHeader("Content-Type", "text/plain; charset=utf-8");
		res.setHeader("Cache-Control", "public, max-age=30, s-maxage=30");
		res.end("logo proxy error: " + (error && error.message ? error.message : String(error)));
	}
};
