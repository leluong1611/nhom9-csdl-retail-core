const test = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");

test("Báo giá lại thất bại không giữ số tiền cũ hoặc cho phép thanh toán", async () => {
    const elements = {};
    const get = id => elements[id] ??= {
        rows: [], value: "", dataset: {}, replaceChildren() {},
        addEventListener(name, fn) { this[name] = fn; }
    };
    const responses = [
        { ok: true, json: async () => ({ total: "45000" }) },
        { ok: false }
    ];
    vm.runInNewContext(fs.readFileSync(__dirname + "/../../src/Retail.Web/wwwroot/js/sale-quote.js", "utf8"), {
        document: { getElementById: get }, URLSearchParams, clearTimeout, AbortController,
        FormData: class extends Map { constructor() { super(); } }, fetch: async () => responses.shift(),
        retailLookup: { find: async () => [], money: String }
    });
    await get("quote-sale").click();
    assert.equal(get("quote-total").textContent, "45000");
    assert.equal(get("confirm-sale").disabled, false);
    const retry = get("quote-sale").click();
    assert.equal(get("quote-total").textContent, "—");
    await retry;
    assert.equal(get("Total").value, "0");
    assert.equal(get("confirm-sale").disabled, true);
    assert.match(get("quote-status").textContent, /Kiểm tra/);
});
