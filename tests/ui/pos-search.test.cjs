const test = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");

function setup() {
    let tick;
    const nodes = {};
    const get = id => nodes[id] ??= {
        rows: [], value: "", replaceChildren(...items) { this.items = items; },
        addEventListener(key, handler) { this[key] = handler; }
    };
    vm.runInNewContext(fs.readFileSync(__dirname + "/../../src/Retail.Web/wwwroot/js/sale-quote.js", "utf8"), {
        document: { getElementById: get }, AbortController, clearTimeout,
        setTimeout(fn) { tick = fn; },
        retailLookup: { find: async (_, term) => {
            if (term) throw Error("offline");
            return [];
        } }
    });
    return { get, runSearch: () => tick() };
}

test("Không thể chọn kết quả cũ khi đổi từ khóa và mất mạng", async () => {
    const { get, runSearch } = setup();
    await Promise.resolve();
    const results = get("pos-products");
    results.replaceChildren({ code: "SP1" });
    get("pos-search").value = "SP2";
    get("pos-search").input();
    assert.equal(results.items.length, 0);
    await runSearch();
    assert.equal(results.items.length, 0);
    assert.match(get("pos-search-status").textContent, /Chưa tải/);
});

test("Đổi mã khách phải bỏ tên cũ và phân biệt mã chưa xác nhận với khách lẻ", () => {
    const { get } = setup();
    const customer = get("Customer");
    const label = get("pos-customer");
    customer.value = "KH1";
    customer["retail:option"]({ detail: { name: "An" } });
    assert.equal(label.textContent, "An");
    customer.value = "KH2";
    customer.input();
    assert.doesNotMatch(label.textContent, /An/);
    customer["retail:option"]({ detail: null });
    assert.match(label.textContent, /chưa xác nhận/i);
    customer.value = "";
    customer.input();
    assert.match(label.textContent, /khách lẻ/i);
});
