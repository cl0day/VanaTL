(() => {
if (location.hostname !== 'store.steampowered.com' || !document.body) return;
if (window.__usdtl) { window.__usdtl(__RATE__, __ON__); return; }
const PRICE = /^\s*\$\s?(\d{1,3}(?:,\d{3})*|\d+)(?:\.(\d{1,2}))?(?:\s*USD)?\s*$/;
const MARK = "data-usdtl";
const SKIP = [
  "script,style,textarea,option,[contenteditable]",
  ".discount_original_price,strike,s,del",
  // eski fiyat
  "#header_wallet_balance,.accountBalance",
  // cüzdan
  ".review_box,.apphub_CardTextContent,.commentthread_area"
  // kullanıcı yazıları
].join(",");
const money = new Intl.NumberFormat("tr-TR", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
let rate = 0;
let enabled = true;
function toCents(text) {
  const m = PRICE.exec(text);
  if (!m) return null;
  return Number(m[1].replace(/,/g, "")) * 100 + Number((m[2] ?? "").padEnd(2, "0"));
}
function struck(el) {
  for (let i = 0; el && i < 3; i++, el = el.parentElement) {
    if (getComputedStyle(el).textDecorationLine.includes("line-through")) return true;
  }
  return false;
}
function label(node) {
  const parent = node.parentElement;
  if (!parent || parent.closest(`[${MARK}]`)) return;
  const next = node.nextSibling;
  const old = next instanceof HTMLElement && next.hasAttribute(MARK) ? next : null;
  const cents = toCents(node.data);
  if (!enabled || rate <= 0 || cents === null || cents === 0 || parent.closest(SKIP) || struck(parent)) {
    old?.remove();
    return;
  }
  const text = ` (≈ ${money.format(Math.round(cents * rate) / 100)} TL)`;
  if (old) {
    if (old.textContent !== text) old.textContent = text;
    return;
  }
  const span = document.createElement("span");
  span.setAttribute(MARK, "");
  span.style.cssText = "display:inline-block;margin-left:4px;font-size:11px;font-weight:400;white-space:nowrap;text-decoration:none;opacity:.85";
  span.textContent = text;
  parent.insertBefore(span, next);
}
function scan(root) {
  if (root instanceof Text) return label(root);
  if (!(root instanceof Element) || root.hasAttribute(MARK)) return;
  root.querySelectorAll(`[${MARK}]`).forEach((s) => {
    const prev = s.previousSibling;
    if (!(prev instanceof Text) || toCents(prev.data) === null) s.remove();
  });
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  const nodes = [];
  while (walker.nextNode()) nodes.push(walker.currentNode);
  nodes.forEach(label);
}
function watch() {
  const pending = /* @__PURE__ */ new Set();
  let queued = false;
  new MutationObserver((records) => {
    for (const r of records) {
      if (r.type === "characterData") pending.add(r.target);
      else {
        r.addedNodes.forEach((n) => pending.add(n));
        if (r.removedNodes.length) pending.add(r.target);
      }
    }
    if (queued || !pending.size) return;
    queued = true;
    requestAnimationFrame(() => {
      queued = false;
      const batch = [...pending];
      pending.clear();
      batch.filter((n) => n.isConnected).forEach(scan);
    });
  }).observe(document.body, { childList: true, characterData: true, subtree: true });
}
rate = __RATE__;
enabled = __ON__;
watch();
scan(document.body);
window.__usdtl = (r, e) => {
  if (r === rate && e === enabled) return;
  rate = r;
  enabled = e;
  scan(document.body);
};
})();
