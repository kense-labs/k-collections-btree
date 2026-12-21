namespace collections_btree;
import std;
// B+ tree. Internal entries store (maximum key, child index), leaves store (key, value).
struct Pair { key: i64 = 0, value: i64 = 0 }
struct Node { leaf: bool = true, n: i64 = 0, next: i64 = -1, items: Pair[9] = [default<Pair>(); 9] }
struct Tree { root: i64 = -1, free: i64 = -1, size: i64 = 0, nodes: Node[>..] = [] }
inline fn btree_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "not found"; } return "updated"; }
inline fn alloc(t: Tree&, leaf: bool) -> i64 {
    let id = t.free;
    if id < 0 || id >= t.nodes.len { t.nodes.push(Node { leaf: leaf, .. }); return t.nodes.len - 1; }
    t.free = t.nodes[id].next; t.nodes[id].leaf = leaf; t.nodes[id].n = 0; t.nodes[id].next = -1; return id;
}
inline fn release(t: Tree&, id: i64) {
    if id >= 0 && id < t.nodes.len { t.nodes[id].next = t.free; t.free = id; }
}
inline fn lower(node: Node&, key: i64) -> i64 {
    let n = if node.n < 0 { 0 } else if node.n > 8 { 8 } else { node.n };
    var i = 0;
    while i < n && node.items[i].key < key { i += 1; }
    return i;
}
inline fn seek_ge(t: Tree&, key: i64, out: Pair&) -> i64 {
    var id = t.root;
    let nlen = t.nodes.len;
    while id >= 0 && id < nlen {
        let pos = lower(t.nodes[id], key); if pos == t.nodes[id].n { return 1; }
        let p = t.nodes[id].items[pos & 7];
        if t.nodes[id].leaf { out.key = p.key; out.value = p.value; return 0; } id = p.value;
    }
    return 1;
}
inline fn link(t: Tree&, id: i64) -> Pair {
    let k = if id >= 0 && id < t.nodes.len && t.nodes[id].n > 0 && t.nodes[id].n <= 9 { t.nodes[id].items[t.nodes[id].n - 1].key } else { 0 };
    return Pair { key: k, value: id };
}
inline fn insert_at(node: Node&, pos: i64, p: Pair) {
    var i = if node.n < 0 { 0 } else if node.n > 8 { 8 } else { node.n };
    while i > pos && i > 0 && i < 9 { node.items[i] = node.items[i - 1]; i -= 1; }
    if pos >= 0 && pos < 9 { node.items[pos] = p; }
    node.n += 1;
}
inline fn remove_at(node: Node&, pos: i64) {
    let lim = if node.n > 9 { 9 } else { node.n };
    let start = if pos < 0 { 0 } else { pos };
    for i in start + 1..lim { if i > 0 && i < 9 { node.items[i - 1] = node.items[i]; } }
    node.n -= 1;
}
inline fn split_node(t: Tree&, id: i64) -> i64 {
    if id < 0 || id >= t.nodes.len { return -1; }
    let leaf = t.nodes[id].leaf; let other = alloc(t, leaf);
    if id < t.nodes.len && other >= 0 && other < t.nodes.len {
        for i in 5 { let item = t.nodes[id].items[i + 4]; t.nodes[other].items[i] = item; }
        t.nodes[id].n = 4; t.nodes[other].n = 5;
        if leaf { let old = t.nodes[id].next; t.nodes[other].next = old; t.nodes[id].next = other; }
    }
    return other;
}
inline fn put(t: Tree&, key: i64, value: i64) -> i64 {
    if t.root < 0 { let id = alloc(t, true); t.root = id; }
    var path: i64[8] = [0; 8]; var depth = 0;
    var cur = t.root;
    while cur >= 0 && cur < t.nodes.len && !t.nodes[cur].leaf {
        var pos = lower(t.nodes[cur], key);
        if pos == t.nodes[cur].n { pos -= 1; }
        let idx = pos & 7;
        path[depth & 7] = (cur << 3) | idx; depth += 1;
        cur = t.nodes[cur].items[idx].value;
    }
    if cur < 0 || cur >= t.nodes.len { return 0; }
    let pos = lower(t.nodes[cur], key);
    let n = t.nodes[cur].n;
    if pos < n && t.nodes[cur].items[pos & 7].key == key {
        t.nodes[cur].items[pos & 7].value = value; return 2;
    }
    insert_at(t.nodes[cur], pos, Pair { key: key, value: value }); t.size += 1;
    var right = -1;
    if t.nodes[cur].n > 8 { right = split_node(t, cur); }
    else if pos < n { return 0; }
    var child = cur;
    while depth > 0 {
        depth -= 1;
        let entry = path[depth & 7]; let par = entry >> 3; let idx = entry & 7;
        if par < 0 || par >= t.nodes.len { break; }
        let left_link = link(t, child); t.nodes[par].items[idx] = left_link;
        if right >= 0 {
            let r = link(t, right); insert_at(t.nodes[par], idx + 1, r);
            if t.nodes[par].n > 8 { right = split_node(t, par); } else { right = -1; }
        } else if idx + 1 < t.nodes[par].n { break; }
        child = par;
    }
    if right >= 0 {
        let nr = alloc(t, false); let a = link(t, child); let b = link(t, right);
        if nr >= 0 && nr < t.nodes.len { insert_at(t.nodes[nr], 0, a); insert_at(t.nodes[nr], 1, b); t.root = nr; }
    }
    return 0;
}
// Repack adjacent siblings. Merge if they fit, otherwise redistribute evenly.
inline fn balance(t: Tree&, id: i64, pos: i64) {
    if id < 0 || id >= t.nodes.len || pos < 0 || pos + 1 >= 9 { return; }
    let a = t.nodes[id].items[pos].value; let b = t.nodes[id].items[pos + 1].value;
    if a < 0 || a >= t.nodes.len || b < 0 || b >= t.nodes.len { return; }
    let na = if t.nodes[a].n < 0 { 0 } else if t.nodes[a].n > 8 { 8 } else { t.nodes[a].n };
    let nb = if t.nodes[b].n < 0 { 0 } else if t.nodes[b].n > 8 { 8 } else { t.nodes[b].n };
    let total = na + nb;
    if total <= 8 {
        for i in nb { if na + i < 9 { t.nodes[a].items[na + i] = t.nodes[b].items[i]; } }
        t.nodes[a].n = total;
        let left = link(t, a); t.nodes[id].items[pos] = left;
        let next = t.nodes[b].next; t.nodes[a].next = next; remove_at(t.nodes[id], pos + 1); release(t, b);
    } else {
        let cut = total >> 1;
        if na > cut {
            let move = na - cut;
            var i = nb - 1;
            while i >= 0 { let dst = i + move; if dst < 9 && i < 9 { t.nodes[b].items[dst] = t.nodes[b].items[i]; } i -= 1; }
            for k in move { if cut + k < 9 && k < 9 { t.nodes[b].items[k] = t.nodes[a].items[cut + k]; } }
        } else {
            let move = cut - na;
            for k in move { if na + k < 9 && k < 9 { t.nodes[a].items[na + k] = t.nodes[b].items[k]; } }
            let rem = nb - move;
            for k in rem { if move + k < 9 && k < 9 { t.nodes[b].items[k] = t.nodes[b].items[move + k]; } }
        }
        t.nodes[a].n = cut; t.nodes[b].n = total - cut;
        let left = link(t, a); t.nodes[id].items[pos] = left;
        let right = link(t, b); t.nodes[id].items[pos + 1] = right;
    }
}
inline fn erase(t: Tree&, key: i64) -> i64 {
    let rid = t.root; if rid < 0 { return 1; }
    var path: i64[8] = [0; 8]; var depth = 0;
    var cur = rid;
    loop {
        if cur < 0 || cur >= t.nodes.len { return 1; }
        let pos = lower(t.nodes[cur], key);
        let n = t.nodes[cur].n;
        if pos == n { return 1; }
        let p = t.nodes[cur].items[pos & 7];
        if t.nodes[cur].leaf {
            if p.key != key { return 1; }
            remove_at(t.nodes[cur], pos);
            break;
        }
        path[depth & 7] = (cur << 3) | (pos & 7); depth += 1;
        cur = p.value;
    }
    t.size -= 1;
    var child = cur;
    while depth > 0 {
        depth -= 1;
        let entry = path[depth & 7]; let par = entry >> 3; let idx = entry & 7;
        if par < 0 || par >= t.nodes.len { break; }
        if child >= 0 && child < t.nodes.len && t.nodes[child].n < 4 {
            balance(t, par, if idx == 0 { 0 } else { idx - 1 });
        } else {
            let updated = link(t, child);
            if t.nodes[par].items[idx].key == updated.key { break; }
            t.nodes[par].items[idx] = updated;
        }
        child = par;
    }
    if t.size == 0 { release(t, rid); t.root = -1; }
    else if rid < t.nodes.len && !t.nodes[rid].leaf && t.nodes[rid].n == 1 { t.root = t.nodes[rid].items[0].value; release(t, rid); }
    return 0;
}
inline fn entries(t: Tree&, out: Pair[>..]&) {
    var id = t.root; if id < 0 { return; }
    while id >= 0 && id < t.nodes.len && !t.nodes[id].leaf { id = t.nodes[id].items[0].value; }
    while id >= 0 && id < t.nodes.len {
        let lim = if t.nodes[id].n < 0 { 0 } else if t.nodes[id].n > 9 { 9 } else { t.nodes[id].n };
        for i in lim { out.push(t.nodes[id].items[i]); }
        id = t.nodes[id].next;
    }
}
inline fn get(t: Tree&, key: i64, out: i64&) -> bool {
    var p = Pair { .. };
    if seek_ge(t, key, p) == 0 && p.key == key { out = p.value; return true; }
    return false;
}
inline fn contains(t: Tree&, key: i64) -> bool {
    var p = Pair { .. };
    return seek_ge(t, key, p) == 0 && p.key == key;
}
inline fn min_pair(t: Tree&, out: Pair&) -> bool {
    var id = t.root;
    let nlen = t.nodes.len;
    if id < 0 || id >= nlen { return false; }
    while id >= 0 && id < nlen && !t.nodes[id].leaf { id = t.nodes[id].items[0].value; }
    if id < 0 || id >= nlen || t.nodes[id].n <= 0 { return false; }
    out = t.nodes[id].items[0];
    return true;
}
inline fn max_pair(t: Tree&, out: Pair&) -> bool {
    var id = t.root;
    let nlen = t.nodes.len;
    if id < 0 || id >= nlen { return false; }
    while id >= 0 && id < nlen && !t.nodes[id].leaf {
        let n = t.nodes[id].n;
        if n <= 0 { return false; }
        id = t.nodes[id].items[(n - 1) & 7].value;
    }
    if id < 0 || id >= nlen || t.nodes[id].n <= 0 { return false; }
    out = t.nodes[id].items[(t.nodes[id].n - 1) & 7];
    return true;
}
inline fn len(t: Tree&) -> i64 { return t.size; }
inline fn is_empty(t: Tree&) -> bool { return t.size == 0; }
inline fn clear(t: Tree&) { t.root = -1; t.free = -1; t.size = 0; t.nodes = []; }
