// Extraits de js/app.js (branche monde-virtuel), pour tests/test_listes_node.gd.
// Les blocs entre « COPIE EXACTE » sont recopiés tels quels (le test vérifie, si git est là,
// qu'ils sont toujours dans js/app.js). Le reste adapte readLangInput()/checkCards() sans le DOM.

// COPIE EXACTE DÉBUT
function normalizeApostrophes(str) {
  if (!str) return str;

  // Remplace toutes les variantes d'apostrophes par l'apostrophe standard (U+0027)
  return str
    .replace(/\u2019/g, "'")  // Apostrophe courbe droite (U+2019) iOS → standard
    .replace(/\u2018/g, "'")  // Apostrophe courbe gauche (U+2018) → standard
    .replace(/`/g, "'")       // Accent grave (U+0060) → standard
    .replace(/´/g, "'")        // Accent aigu (U+00B4) → standard
    .replace(/\u2032/g, "'")  // Prime (U+2032) → standard
    .replace(/\u02BC/g, "'"); // Modifier letter apostrophe (U+02BC) → standard
}
// COPIE EXACTE FIN

// COPIE EXACTE DÉBUT
function parseCards(text) {
  const pairs = [];
  const errors = [];
  text.split('\n').forEach((raw, i) => {
    const line = normalizeApostrophes(raw.trim());
    if (!line) return;
    const sep = line.includes('|') ? '|' : '=';
    const parts = line.split(sep);
    const q = (parts[0] || '').trim().replace(/\s+/g, ' ');
    const a = parts.slice(1).join(sep).trim().replace(/\s+/g, ' ');
    if (parts.length < 2) errors.push(`Ligne ${i + 1} : il manque le « = » entre la question et la réponse`);
    else if (parts.length > 2) errors.push(`Ligne ${i + 1} : plusieurs « ${sep} ». Sépare la question et la réponse par un seul « | »`);
    else if (!q || !a) errors.push(`Ligne ${i + 1} : question ou réponse vide`);
    else pairs.push({ q, a });
  });
  return { pairs, errors };
}
// COPIE EXACTE FIN

// COPIE EXACTE DÉBUT
function translationsOf(pairs) {
  const translations = {};
  pairs.forEach(p => { translations[p.a] = p.q; });
  return translations;
}
// COPIE EXACTE FIN

// ── Adaptations sans le DOM (les lignes de calcul sont celles de js/app.js) ──

// createListFromManualInput() / saveEditedList() : découpage des mots
function decouperMots(wordsText) {
  // Normalise les apostrophes pour avoir un format standard
  const words = wordsText.split(/[\n,]+/)
    .map(w => normalizeApostrophes(w.trim()))
    .filter(w => w);
  return words;
}

// readLangInput() puis checkCards() : { pairs, errors }
function lireLangue(text, langFrom, langTo) {
  const parsed = parseCards(text);
  if (langFrom === langTo) parsed.errors.unshift('Choisis deux langues différentes');
  // La traduction est la clé du mot (lieu, progression) : pas de doublon
  const seen = new Set();
  parsed.pairs.forEach(p => {
    if (seen.has(p.a)) parsed.errors.push(`« ${p.a} » est écrit deux fois comme traduction`);
    seen.add(p.a);
  });
  const errors = parsed.errors.length > 0 ? parsed.errors
    : ((parsed.items || parsed.pairs).length === 0 ? ['Rien de détecté'] : []);
  return { pairs: parsed.pairs, errors };
}

// Storage.updateCardList() : l'ancien élément (son id) retrouvé pour chaque nouvel élément
function associer(old, items, Revision) {
  const taken = new Set();
  const claim = (test) => {
    const card = old.find(c => !taken.has(c.id) && test(c));
    if (card) taken.add(card.id);
    return card;
  };
  const matches = items.map(it => claim(c => Revision.memeCle(c, it)));
  items.forEach((it, i) => { if (!matches[i]) matches[i] = claim(c => Revision.memeSecondeCle(c, it)); });
  if (items.length === old.length) {
    items.forEach((it, i) => {
      if (!matches[i]) matches[i] = claim(c => c === old[i] && (c.kind === 'lecon') === (it.kind === 'lecon'));
    });
  }
  return matches.map(m => (m ? m.id : null));
}
