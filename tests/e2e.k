import std;
import collections_btree from "..";
recursive fn inspect(t: collections_btree::Tree&, id: i64, depth: i64, leaf_depth: i64&) {
    let node = t.nodes[id]; assert(node.n <= 8 && node.n > 0 && (id == t.root || node.n >= 4));
    if node.leaf { if leaf_depth < 0 { leaf_depth = depth; } assert(leaf_depth == depth); }
    for i in node.n {
        if i > 0 { assert(node.items[i - 1].key < node.items[i].key); }
        if !node.leaf { let child = node.items[i].value; let c = t.nodes[child]; assert(c.items[c.n - 1].key == node.items[i].key); inspect(t, child, depth + 1, leaf_depth); }
    }
}
fn check(t: collections_btree::Tree&, ref: const i64[:]) {
    var entries: collections_btree::Pair[>..] = []; collections_btree::entries(t, entries);
    var n = 0; for j in ref.len { if ref[j] != 0 { assert(entries[n].key == j && entries[n].value == ref[j]); n += 1; } }
    assert(n == collections_btree::len(t) && entries.len == n); var depth = -1;
    if n > 0 { inspect(t, t.root, 0, depth); } else { assert(t.root == -1 && collections_btree::is_empty(t)); }
}
fn main() {
    var t = collections_btree::Tree { .. }; var ref: i64[521] = [0; 521]; var p = collections_btree::Pair { value: 9, .. }; var v: i64 = 0;
    assert(collections_btree::is_empty(t) && !collections_btree::min_pair(t, p) && !collections_btree::max_pair(t, p) && !collections_btree::contains(t, 0));
    assert(collections_btree::btree_diagnostic(collections_btree::seek_ge(t, 0, p)) == "not found" && p.value == 9);
    for pass in 2 {
        for i in 521 { let key = i * 173 % 521; ref[key] = i + 1; assert(collections_btree::put(t, key, i + 1) == 0); check(t, ref[..]); }
        assert(collections_btree::put(t, 1, 42) == 2); ref[1] = 42; check(t, ref[..]);
        assert(collections_btree::contains(t, 1) && collections_btree::get(t, 1, v) && v == 42 && !collections_btree::get(t, 9999, v));
        assert(collections_btree::min_pair(t, p) && p.key == 0);
        assert(collections_btree::max_pair(t, p) && p.key == 520);
        for i in 521 { let key = i * 103 % 521; ref[key] = 0; assert(collections_btree::erase(t, key) == 0 && collections_btree::erase(t, key) == 1); check(t, ref[..]); }
    }
    var other = collections_btree::Tree { .. }; assert(collections_btree::put(other, 9223372036854775807, 7) == 0 && collections_btree::seek_ge(other, -9223372036854775807 - 1, p) == 0 && p.value == 7 && t.size == 0);
    collections_btree::clear(other);
    assert(collections_btree::is_empty(other) && collections_btree::len(other) == 0);
    print("E2E OK");
}
