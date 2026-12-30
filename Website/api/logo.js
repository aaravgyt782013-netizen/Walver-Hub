// Walver Hub logo proxy — serves the real PNG as binary so executors can writefile() +
// getcustomasset() it. raw.githubusercontent is blocked on some networks; this endpoint is on the
// same host as the loader, which is proven to work.
const REPO = "aaravgyt782013-netizen/Walver-Hub";
const BRANCH = "refs/heads/main";
const PATH = "Assets/Logo.png";

module.exports = async (req, res) => {
	try {
		const upstream = "https://raw.githubusercontent.com/" + REPO + "/" + BRANCH + "/" + PATH
			+ "?t=" + Date.now();
		const response = await fetch(upstream, { headers: { "Cache-Control": "no-cache" } });
		if (!response.ok) {
			res.statusCode = 502;
			res.setHeader("Content-Type", "text/plain; charset=utf-8");
			res.end("logo upstream " + response.status);
			return;
		}
		const buffer = Buffer.from(await response.arrayBuffer());
		res.statusCode = 200;
		res.setHeader("Content-Type", "image/png");
		res.setHeader("Access-Control-Allow-Origin", "*");
		res.setHeader("Cache-Control", "public, max-age=300");
		res.end(buffer);
	} catch (error) {
		res.statusCode = 502;
		res.setHeader("Content-Type", "text/plain; charset=utf-8");
		res.end("logo proxy error: " + (error && error.message ? error.message : String(error)));
	}
};
