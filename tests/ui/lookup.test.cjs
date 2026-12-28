const test = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");

test("Đổi kho phải xóa gợi ý và tồn kho cũ ngay cả khi API lỗi", async () => {
    const warehouse = { value: "A" };
    const list = { replaceChildren(...items) { this.items = items; } };
    const input = {
        value: "SP1", dataset: { lookup: "product", stockWarehouse: "Warehouse" },
        matches: () => true, getAttribute: () => "products", isConnected: true,
        dispatchEvent(event) { this.item = event.detail; }
    };
    let lookup, tick;
    const document = {
        addEventListener(name, fn) { if (name === "input") lookup = () => fn({ target: input }); },
        getElementById: id => id === "Warehouse" ? warehouse : list,
        createElement: () => ({})
    };
    vm.runInNewContext(fs.readFileSync(__dirname + "/../../src/Retail.Web/wwwroot/js/retail-lookup.js", "utf8"), {
        document, URL, CustomEvent, AbortController, clearTimeout, location: { origin: "http://localhost" },
        setTimeout(fn) { tick = fn; },
        fetch: async url => ({
            ok: url.searchParams.get("warehouse") === "A",
            json: async () => [{ code: "SP1", name: "Áo", stock: 8 }]
        })
    });
    lookup();
    await tick();
    assert.equal(input.item.stock, 8);
    warehouse.value = "B";
    lookup();
    assert.equal(input.item, null);
    assert.equal(list.items.length, 0);
    await tick();
    assert.equal(input.item, null);
});
