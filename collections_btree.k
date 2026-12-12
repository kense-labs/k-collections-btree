namespace collections_btree;
import std;
// B+ tree. Internal entries store (maximum key, child index), leaves store (key, value).
struct Pair { key: i64 = 0, value: i64 = 0 }
struct Node { leaf: bool = true, n: i64 = 0, next: i64 = -1, items: Pair[9] = [default<Pair>(); 9] }
struct Tree { root: i64 = -1, free: i64 = -1, size: i64 = 0, nodes: Node[>..] = [] }
fn btree_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "not found"; } return "updated"; }
fn alloc(t: Tree&, leaf: bool) -> i64 {
    let node = Node { leaf: leaf, .. }; if t.free < 0 { t.nodes.push(node); return t.nodes.len - 1; }
    let id = t.free; t.free = t.nodes[id].next; t.nodes[id] = node; return id;
}
fn release(t: Tree&, id: i64) { t.nodes[id] = Node { next: t.free, .. }; t.free = id; }
fn lower(node: Node&, key: i64) -> i64 {
    var i = 0; while i < node.n && node.items[i].key < key { i += 1; } return i;
}
fn seek_ge(t: Tree&, key: i64, out: Pair&) -> i64 {
    var id = t.root; while id >= 0 {
        let pos = lower(t.nodes[id], key); if pos == t.nodes[id].n { return 1; }
        let p = t.nodes[id].items[pos]; if t.nodes[id].leaf { out.key = p.key; out.value = p.value; return 0; } id = p.value;
    }
    return 1;
}
fn link(t: Tree&, id: i64) -> Pair { return Pair { key: t.nodes[id].items[t.nodes[id].n - 1].key, value: id }; }
fn insert_at(node: Node&, pos: i64, p: Pair) {
    var i = node.n; while i > pos { node.items[i] = node.items[i - 1]; i -= 1; } node.items[pos] = p; node.n += 1;
}
fn remove_at(node: Node&, pos: i64) {
    for i in pos + 1..node.n { node.items[i - 1] = node.items[i]; } node.n -= 1;
}
// Return the index of a newly split right node, or -1.
recursive fn insert_node(t: Tree&, id: i64, p: Pair) -> i64 {
    var pos = lower(t.nodes[id], p.key);
    if t.nodes[id].leaf {
        if pos < t.nodes[id].n && t.nodes[id].items[pos].key == p.key { t.nodes[id].items[pos] = p; return -1; }
        insert_at(t.nodes[id], pos, p); t.size += 1;
    } else {
        if pos == t.nodes[id].n { pos -= 1; }
        let child = t.nodes[id].items[pos].value; let right = insert_node(t, child, p);
        let left_link = link(t, child); t.nodes[id].items[pos] = left_link;
        if right >= 0 { let r = link(t, right); insert_at(t.nodes[id], pos + 1, r); }
    }
    if t.nodes[id].n <= 8 { return -1; }
    let leaf = t.nodes[id].leaf; let other = alloc(t, leaf);
    for i in 5 { let item = t.nodes[id].items[i + 4]; t.nodes[other].items[i] = item; }
    t.nodes[id].n = 4; t.nodes[other].n = 5;
    if leaf { let old = t.nodes[id].next; t.nodes[other].next = old; t.nodes[id].next = other; }
    return other;
}
fn put(t: Tree&, key: i64, value: i64) -> i64 {
    if t.root < 0 { let id = alloc(t, true); t.root = id; }
    let before = t.size; let left = t.root; let right = insert_node(t, left, Pair { key: key, value: value });
    if right >= 0 {
        let id = alloc(t, false); let a = link(t, left); let b = link(t, right);
        insert_at(t.nodes[id], 0, a); insert_at(t.nodes[id], 1, b); t.root = id;
    }
    return if t.size == before { 2 } else { 0 };
}
// Repack adjacent siblings. Merge if they fit, otherwise redistribute evenly.
fn balance(t: Tree&, id: i64, pos: i64) {
    let a = t.nodes[id].items[pos].value; let b = t.nodes[id].items[pos + 1].value;
    let n = t.nodes[a].n; let total = n + t.nodes[b].n; var temp: Pair[16] = [default<Pair>(); 16];
    for i in n { temp[i] = t.nodes[a].items[i]; } for i in t.nodes[b].n { temp[n + i] = t.nodes[b].items[i]; }
    let cut = if total <= 8 { total } else { total / 2 };
    for i in cut { t.nodes[a].items[i] = temp[i]; } t.nodes[a].n = cut;
    let left = link(t, a); t.nodes[id].items[pos] = left;
    if cut == total {
        let next = t.nodes[b].next; t.nodes[a].next = next; remove_at(t.nodes[id], pos + 1); release(t, b);
    } else {
        for i in cut..total { t.nodes[b].items[i - cut] = temp[i]; } t.nodes[b].n = total - cut;
        let right = link(t, b); t.nodes[id].items[pos + 1] = right;
    }
}
recursive fn delete_node(t: Tree&, id: i64, key: i64) -> bool {
    let pos = lower(t.nodes[id], key); if pos == t.nodes[id].n { return false; }
    let p = t.nodes[id].items[pos];
    if t.nodes[id].leaf { if p.key != key { return false; } remove_at(t.nodes[id], pos); return true; }
    if !delete_node(t, p.value, key) { return false; }
    if t.nodes[p.value].n < 4 { balance(t, id, if pos == 0 { 0 } else { pos - 1 }); }
    else { let updated = link(t, p.value); t.nodes[id].items[pos] = updated; }
    return true;
}
fn erase(t: Tree&, key: i64) -> i64 {
    let id = t.root; if id < 0 || !delete_node(t, id, key) { return 1; }
    t.size -= 1;
    if t.size == 0 { release(t, id); t.root = -1; }
    else if !t.nodes[id].leaf && t.nodes[id].n == 1 { t.root = t.nodes[id].items[0].value; release(t, id); }
    return 0;
}
fn entries(t: Tree&, out: Pair[>..]&) {
    var id = t.root; if id < 0 { return; } while !t.nodes[id].leaf { id = t.nodes[id].items[0].value; }
    while id >= 0 { for i in t.nodes[id].n { out.push(t.nodes[id].items[i]); } id = t.nodes[id].next; }
}
