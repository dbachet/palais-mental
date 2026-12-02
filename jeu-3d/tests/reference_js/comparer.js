// Exécute le JS d'origine (revision.js et extraits de app.js) sur les textes d'un fichier JSON
// et écrit les résultats en JSON, pour tests/test_listes_node.gd.
// Utilisation : node comparer.js entree.json sortie.json
const fs = require('fs');
const vm = require('vm');
const path = require('path');

const ctx = vm.createContext({});
const lire = f => fs.readFileSync(path.join(__dirname, f), 'utf8');
vm.runInContext(lire('app_extraits.js'), ctx);
vm.runInContext(lire('revision.js') + '\n;this.Revision = Revision;', ctx);

const entree = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const R = ctx.Revision;
const sortie = {
  revision: entree.revision.map(t => R.parse(t)),
  texteDe: entree.revision.map(t => R.texteDe(R.parse(t).items)),
  mots: entree.mots.map(t => ctx.decouperMots(t)),
  cartes: entree.langue.map(l => ctx.parseCards(l[0])),
  langue: entree.langue.map(l => ctx.lireLangue(l[0], l[1], l[2])),
  traductions: entree.langue.map(l => ctx.translationsOf(ctx.parseCards(l[0]).pairs)),
  // Associations : ancien texte → nouveau texte (les anciens éléments ont l'id 1, 2, 3…)
  associations: entree.associations.map(([avant, apres]) => {
    const old = R.parse(avant).items.map((it, i) => Object.assign({ id: i + 1 }, it));
    return ctx.associer(old, R.parse(apres).items, R);
  }),
  cles: entree.cles.map(([a, b]) => [R.memeCle(a, b), R.memeSecondeCle(a, b)])
};
fs.writeFileSync(process.argv[3], JSON.stringify(sortie));
