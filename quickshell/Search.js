.pragma library

// Ranks items by name, prefixes and word starts first; descriptions only match as a whole.
function score(text, query) {
    const haystack = text.toLowerCase();
    const needle = query.toLowerCase();
    const at = haystack.indexOf(needle);
    if (at === 0)
        return 100;
    if (at > 0)
        return /\W/.test(haystack[at - 1]) ? 80 : 60;
    let from = -1, total = 0;
    for (const char of needle) {
        const found = haystack.indexOf(char, from + 1);
        if (found < 0)
            return 0;
        total += found === from + 1 || found === 0 || /\W/.test(haystack[found - 1]) ? 3 : 1;
        from = found;
    }
    return total * 20 / needle.length;
}

function filter(items, query) {
    if (!query)
        return items;
    return items.map(item => ({ item, score: score(item.name, query) + ((item.detail || "").toLowerCase().includes(query.toLowerCase()) ? 20 : 0) }))
        .filter(entry => entry.score >= 20)
        .sort((a, b) => b.score + (b.item.boost || 0) - a.score - (a.item.boost || 0))
        .map(entry => entry.item);
}
