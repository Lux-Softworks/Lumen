function __lumenIsSpaceCode(c) {
  return (
    c === 32 ||
    c === 9 ||
    c === 10 ||
    c === 13 ||
    c === 11 ||
    c === 12 ||
    c === 0xa0 ||
    c === 0x2028 ||
    c === 0x2029
  );
}

function __lumenNormalizeText(s) {
  if (!s) return '';
  let out = '';
  let prevSpace = false;
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (__lumenIsSpaceCode(c)) {
      if (!prevSpace && out.length > 0) out += ' ';
      prevSpace = true;
    } else {
      out += s[i];
      prevSpace = false;
    }
  }
  while (out.endsWith(' ')) out = out.slice(0, -1);
  return out;
}

function __lumenBuildHaystack() {
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
    acceptNode: function (n) {
      if (!n.parentElement) return NodeFilter.FILTER_REJECT;
      const tag = n.parentElement.tagName;
      if (tag === 'SCRIPT' || tag === 'STYLE' || tag === 'NOSCRIPT' || tag === 'TEMPLATE')
        return NodeFilter.FILTER_REJECT;
      try {
        const cs = window.getComputedStyle(n.parentElement);
        if (cs && (cs.display === 'none' || cs.visibility === 'hidden'))
          return NodeFilter.FILTER_REJECT;
      } catch (_) {}
      return NodeFilter.FILTER_ACCEPT;
    },
  });
  const segments = [];
  let normalized = '';
  let prevSpace = true;
  while (walker.nextNode()) {
    const node = walker.currentNode;
    const v = node.nodeValue || '';
    const segNormStart = normalized.length;
    const charMap = [];
    for (let i = 0; i < v.length; i++) {
      const c = v.charCodeAt(i);
      if (__lumenIsSpaceCode(c)) {
        if (!prevSpace) {
          normalized += ' ';
          charMap.push(i);
          prevSpace = true;
        }
      } else {
        normalized += v[i];
        charMap.push(i);
        prevSpace = false;
      }
    }
    segments.push({
      node: node,
      rawLength: v.length,
      normStart: segNormStart,
      normEnd: normalized.length,
      charMap: charMap,
    });
  }
  while (normalized.endsWith(' ')) {
    normalized = normalized.slice(0, -1);
    if (segments.length > 0) {
      const last = segments[segments.length - 1];
      if (last.charMap.length > 0 && last.normEnd > normalized.length) {
        last.charMap.pop();
        last.normEnd = normalized.length;
      }
    }
  }
  return { normalized: normalized, segments: segments };
}

function __lumenLocateOffset(segments, normIdx, atEnd) {
  for (let s = 0; s < segments.length; s++) {
    const seg = segments[s];
    if (normIdx >= seg.normStart && normIdx < seg.normEnd) {
      const local = normIdx - seg.normStart;
      return { node: seg.node, offset: seg.charMap[local] };
    }
    if (normIdx === seg.normEnd) {
      if (atEnd) {
        if (seg.charMap.length > 0) {
          const lastLocal = seg.charMap[seg.charMap.length - 1];
          return { node: seg.node, offset: lastLocal + 1 };
        }
        return { node: seg.node, offset: seg.rawLength };
      } else if (s + 1 < segments.length) {
        const next = segments[s + 1];
        if (next.charMap.length > 0) {
          return { node: next.node, offset: next.charMap[0] };
        }
      } else {
        if (seg.charMap.length > 0) {
          const lastLocal = seg.charMap[seg.charMap.length - 1];
          return { node: seg.node, offset: lastLocal + 1 };
        }
        return { node: seg.node, offset: seg.rawLength };
      }
    }
  }
  return null;
}
