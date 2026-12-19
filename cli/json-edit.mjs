// bloop · cli/json-edit.mjs
//
// Edits a JSON file as text, so every byte the edit does not touch stays as it
// was: key order, spacing, number spellings like 1.0, and the final newline.
// A settings file in git then shows a diff of exactly the keys bloop added.
//
//   parse(text)                         a tree of nodes with their spans, or throws
//   setMember(text, path, key, value)   add or replace one key of the object at path
//   deleteMember(text, path, key)       take one key out of the object at path
//
// path is a list of keys from the top-level object. Every function returns the
// new text and leaves the input alone.

export function parse(text) {
  let i = 0;
  const fail = (what) => {
    const line = text.slice(0, i).split('\n').length;
    throw new Error(`${what} at line ${line}`);
  };
  const ws = () => { while (i < text.length && ' \t\n\r'.includes(text[i])) i++; };
  const str = () => {
    const start = i;
    i++;
    while (i < text.length && text[i] !== '"') i += text[i] === '\\' ? 2 : 1;
    if (text[i] !== '"') fail('unterminated string');
    i++;
    return { type: 'value', start, end: i, raw: text.slice(start, i) };
  };
  const value = () => {
    ws();
    const c = text[i];
    if (c === '{') return object();
    if (c === '[') return array();
    if (c === '"') return str();
    const m = /^(?:-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?|true|false|null)/.exec(text.slice(i));
    if (!m) fail('unexpected character');
    const start = i;
    i += m[0].length;
    return { type: 'value', start, end: i, raw: m[0] };
  };
  const object = () => {
    const start = i++;
    const members = [];
    ws();
    if (text[i] === '}') { i++; return { type: 'object', start, end: i, members }; }
    for (;;) {
      ws();
      if (text[i] !== '"') fail('expected a key');
      const k = str();
      ws();
      if (text[i] !== ':') fail('expected ":"');
      i++;
      const v = value();
      members.push({ key: JSON.parse(k.raw), keyStart: k.start, value: v });
      ws();
      if (text[i] === ',') { i++; continue; }
      if (text[i] === '}') { i++; return { type: 'object', start, end: i, members }; }
      fail('expected "," or "}"');
    }
  };
  const array = () => {
    const start = i++;
    const items = [];
    ws();
    if (text[i] === ']') { i++; return { type: 'array', start, end: i, items }; }
    for (;;) {
      items.push(value());
      ws();
      if (text[i] === ',') { i++; continue; }
      if (text[i] === ']') { i++; return { type: 'array', start, end: i, items }; }
      fail('expected "," or "]"');
    }
  };
  const root = value();
  ws();
  if (i < text.length) fail('unexpected text after the end');
  return root;
}

function find(root, path) {
  let node = root;
  for (const key of path) {
    const m = node.type === 'object' && node.members.find((x) => x.key === key);
    if (!m) throw new Error(`no object at ${path.join('.')}`);
    node = m.value;
  }
  if (node.type !== 'object') throw new Error(`${path.join('.') || 'the top level'} is not an object`);
  return node;
}

// The whitespace before pos on its line, when nothing else comes before it
function lineIndent(text, pos) {
  const from = text.lastIndexOf('\n', pos - 1) + 1;
  const before = text.slice(from, pos);
  return /^[ \t]*$/.test(before) ? before : null;
}

// One indent step, taken from the first indented key in the file. Two spaces otherwise
function unit(text) {
  const m = /\n([ \t]+)"/.exec(text);
  return m ? m[1] : '  ';
}

function flat(value) {
  if (value === null || typeof value !== 'object') return JSON.stringify(value);
  if (Array.isArray(value)) return `[${value.map(flat).join(', ')}]`;
  const pairs = Object.entries(value).map(([k, v]) => `${JSON.stringify(k)}: ${flat(v)}`);
  return pairs.length ? `{ ${pairs.join(', ')} }` : '{}';
}

function render(value, indent, step) {
  return JSON.stringify(value, null, step).split('\n').join('\n' + indent);
}

// Where the line holding the object's opening brace starts its text
function baseIndent(text, node) {
  const from = text.lastIndexOf('\n', node.start - 1) + 1;
  return /^[ \t]*/.exec(text.slice(from))[0];
}

export function setMember(text, path, key, value, { first = false } = {}) {
  const obj = find(parse(text), path);
  const step = unit(text);
  const k = JSON.stringify(key);
  const have = obj.members.find((m) => m.key === key);
  if (have) {
    const indent = lineIndent(text, have.keyStart) ?? '';
    return text.slice(0, have.value.start) + render(value, indent, step) + text.slice(have.value.end);
  }
  if (obj.members.length === 0) {
    const base = baseIndent(text, obj);
    const inner = base + step;
    const body = `{\n${inner}${k}: ${render(value, inner, step)}\n${base}}`;
    return text.slice(0, obj.start) + body + text.slice(obj.end);
  }
  const anchor = first ? obj.members[0] : obj.members[obj.members.length - 1];
  const indent = lineIndent(text, anchor.keyStart);
  if (indent === null) {
    // An object written on one line stays on one line
    if (first) return text.slice(0, anchor.keyStart) + `${k}: ${flat(value)}, ` + text.slice(anchor.keyStart);
    return text.slice(0, anchor.value.end) + `, ${k}: ${flat(value)}` + text.slice(anchor.value.end);
  }
  const member = `${k}: ${render(value, indent, step)}`;
  if (first) return text.slice(0, obj.start + 1) + `\n${indent}${member},` + text.slice(obj.start + 1);
  return text.slice(0, anchor.value.end) + `,\n${indent}${member}` + text.slice(anchor.value.end);
}

export function deleteMember(text, path, key) {
  const obj = find(parse(text), path);
  const at = obj.members.findIndex((m) => m.key === key);
  if (at < 0) return text;
  if (obj.members.length === 1) return text.slice(0, obj.start) + '{}' + text.slice(obj.end);
  if (at > 0) return text.slice(0, obj.members[at - 1].value.end) + text.slice(obj.members[at].value.end);
  return text.slice(0, obj.members[0].keyStart) + text.slice(obj.members[1].keyStart);
}
