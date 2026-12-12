.pragma library

function siteForWindow(window) {
  if (!window || !window.isFocused) return "";
  const app = String(window.appId || "").toLowerCase();
  if (!/(chrome|chromium|firefox|brave|vivaldi|edge|librewolf|floorp|zen-browser|zen_browser)/.test(app)) return "";
  // Match a site label, not an article which merely mentions the service.
  const title = String(window.title || "").trim()
    .replace(/\s+[-–—|]\s+(?:Google Chrome|Chromium|Mozilla Firefox|Firefox|Brave|Vivaldi|Microsoft Edge|LibreWolf|Floorp|Zen Browser)(?:\s*\([^)]*\))?$/i, "")
    .replace(/^\(\d+\)\s*/, "");
  if (/(?:^|\s[-–—|•·]\s)YouTube$/i.test(title)) return "YouTube";
  if (/(?:^|\s[-–—|•·]\s)Instagram(?: photos and videos)?$/i.test(title)) return "Instagram";
  if (/(?:^|\s[-–—|•·/]\s)(?:Twitter|X)$/i.test(title)) return "Twitter / X";
  return "";
}
