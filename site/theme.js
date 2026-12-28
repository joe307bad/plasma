// The one script on Plasma's documentation. It runs in the head, before the page draws, so a
// reader's choice of light or dark is back in place at once; with no choice the system decides.
(function () {
  var root = document.documentElement, key = "plasma-theme";
  try { var kept = localStorage.getItem(key); if (kept === "light" || kept === "dark") root.dataset.theme = kept; } catch (e) {}
  root.dataset.toggle = "";
  document.addEventListener("click", function (e) {
    if (!e.target.closest || !e.target.closest(".theme")) return;
    var dark = root.dataset.theme ? root.dataset.theme === "dark" : matchMedia("(prefers-color-scheme: dark)").matches;
    root.dataset.theme = dark ? "light" : "dark";
    try { localStorage.setItem(key, root.dataset.theme); } catch (e) {}
  });
})();
