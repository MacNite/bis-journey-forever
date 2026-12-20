/* BiS Journey – web preview. Plain JS, no build step. Data: data.json (built by tools/build_site.py). */
(function () {
  "use strict";

  var D = null;
  var app = document.getElementById("app");
  var lang = localStorage.getItem("bisj-lang") || ((navigator.language || "").slice(0, 2) === "de" ? "deDE" : "enUS");
  var REPO = "https://github.com/MacNite/bis-journey-forever";
  // BiS only by default (like the addon's character page); "1" shows every alternative.
  var showAlts = localStorage.getItem("bisj-alts") === "1";

  // ------------------------------------------------------------------ strings
  var L = {
    enUS: {
      navBuilds: "Builds", navInstances: "Instances", navQuests: "Quests", navItems: "Items", searchPh: "Search items…",
      download: "Download", footer1: "Unofficial fan project, not affiliated with Blizzard Entertainment. Item data and tooltips:",
      tagline: "Best-in-Slot lists, routes and progress tracking for World of Warcraft: Forever – every class, every build.",
      intro: "This page previews the data the addon ships. In game, BiS Journey also tracks what you own, suggests your next step and pops up when a boss drops one of your items.",
      dl: "Download latest release", src: "Source on GitHub",
      f1t: "BiS + alternatives", f1: "Best-in-Slot, two alternatives and an easy option per slot, for every phase.",
      f2t: "How to get it", f2: "Boss, drop chance, quest, vendor, craft or reputation – ranked by effort.",
      f3t: "Progress & next steps", f3: "Tracks equipped and owned items and recommends the most rewarding next run.",
      f4t: "Loot popups & gamepad", f4: "In-dungeon loot hints, full mouse/keyboard and native controller support.",
      chooseBuild: "Choose your class and build", builds: "builds",
      statPrio: "Stat priority", route: "Route", enchants: "Enchants", sources: "Guides used",
      pending: "not identified yet", noItems: "No items listed for this phase yet.",
      showAlts: "Show alternatives", altsOne: "alternative", altsMany: "alternatives",
      draftNote: "Draft list: compiled from community guides, not yet verified in game.",
      itemLevel: "ilvl", reqLevel: "req.", trash: "Trash / other drops", bosses: "bosses", loot: "items",
      dungeon: "Dungeon", raid: "Raid", players: "players", level: "Level", zone: "Zone", name: "Name", rewards: "Rewards",
      search: "Search", allSlots: "All slots", allQualities: "All qualities", results: "results", showing: "showing first",
      verified: "verified", quest: "Quest", craft: "Crafted", vendor: "Vendor", world: "World drop", ah: "Auction House",
      trainer: "Trainer", drop: "Drop", alliance: "Alliance", horde: "Horde", choice: "choice", usedIn: "In BiS lists",
      notFound: "Not found.", phase: "Phase", instancesTitle: "Instances", questsTitle: "Quests", itemsTitle: "Items",
      optional: "optional", skill: "skill",
    },
    deDE: {
      navBuilds: "Builds", navInstances: "Instanzen", navQuests: "Quests", navItems: "Gegenstände", searchPh: "Gegenstände suchen…",
      download: "Download", footer1: "Inoffizielles Fanprojekt, nicht mit Blizzard Entertainment verbunden. Gegenstandsdaten und Tooltips:",
      tagline: "Best-in-Slot-Listen, Routen und Fortschritt für World of Warcraft: Forever – alle Klassen, alle Builds.",
      intro: "Diese Seite zeigt die Daten, die das Addon mitbringt. Im Spiel verfolgt BiS Journey zusätzlich, was du besitzt, schlägt den nächsten Schritt vor und meldet sich, wenn ein Boss einen deiner Gegenstände droppt.",
      dl: "Neueste Version herunterladen", src: "Quellcode auf GitHub",
      f1t: "BiS + Alternativen", f1: "Best-in-Slot, zwei Alternativen und eine einfache Option pro Platz – für jede Phase.",
      f2t: "Woher bekommen", f2: "Boss, Dropchance, Quest, Händler, Handwerk oder Ruf – nach Aufwand sortiert.",
      f3t: "Fortschritt & nächste Schritte", f3: "Erkennt angelegte und vorhandene Gegenstände und empfiehlt den lohnendsten nächsten Run.",
      f4t: "Loot-Hinweise & Gamepad", f4: "Loot-Hinweise im Dungeon, volle Maus-/Tastatur- und native Controller-Unterstützung.",
      chooseBuild: "Wähle Klasse und Build", builds: "Builds",
      statPrio: "Wertepriorität", route: "Route", enchants: "Verzauberungen", sources: "Verwendete Guides",
      pending: "noch nicht identifiziert", noItems: "Für diese Phase sind noch keine Gegenstände eingetragen.",
      showAlts: "Alternativen anzeigen", altsOne: "Alternative", altsMany: "Alternativen",
      draftNote: "Entwurf: aus Community-Guides zusammengestellt, noch nicht im Spiel geprüft.",
      itemLevel: "GS", reqLevel: "ab", trash: "Trash / sonstige Drops", bosses: "Bosse", loot: "Gegenstände",
      dungeon: "Dungeon", raid: "Schlachtzug", players: "Spieler", level: "Stufe", zone: "Gebiet", name: "Name", rewards: "Belohnungen",
      search: "Suche", allSlots: "Alle Plätze", allQualities: "Alle Qualitäten", results: "Treffer", showing: "zeige die ersten",
      verified: "geprüft", quest: "Quest", craft: "Hergestellt", vendor: "Händler", world: "Weltdrop", ah: "Auktionshaus",
      trainer: "Lehrer", drop: "Drop", alliance: "Allianz", horde: "Horde", choice: "Auswahl", usedIn: "In BiS-Listen",
      notFound: "Nicht gefunden.", phase: "Phase", instancesTitle: "Instanzen", questsTitle: "Quests", itemsTitle: "Gegenstände",
      optional: "optional", skill: "Fertigkeit",
    },
  };
  function t(k) { return (L[lang] && L[lang][k]) || L.enUS[k] || k; }

  var SLOTS = ["HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
    "FINGER", "TRINKET", "MAIN_HAND", "OFF_HAND", "RANGED"];
  var SLOT_NAMES = {
    enUS: { HEAD: "Head", NECK: "Neck", SHOULDER: "Shoulder", BACK: "Back", CHEST: "Chest", WRIST: "Wrist", HANDS: "Hands",
      WAIST: "Waist", LEGS: "Legs", FEET: "Feet", FINGER: "Rings", TRINKET: "Trinkets", MAIN_HAND: "Main Hand",
      OFF_HAND: "Off Hand", RANGED: "Ranged / Relic" },
    deDE: { HEAD: "Kopf", NECK: "Hals", SHOULDER: "Schulter", BACK: "Rücken", CHEST: "Brust", WRIST: "Handgelenke",
      HANDS: "Hände", WAIST: "Taille", LEGS: "Beine", FEET: "Füße", FINGER: "Ringe", TRINKET: "Schmuckstücke",
      MAIN_HAND: "Waffenhand", OFF_HAND: "Schildhand", RANGED: "Distanz / Relikt" },
  };
  // equipLoc -> build slot (for the item filter)
  var EQUIP_SLOT = { INVTYPE_HEAD: "HEAD", INVTYPE_NECK: "NECK", INVTYPE_SHOULDER: "SHOULDER", INVTYPE_CLOAK: "BACK",
    INVTYPE_CHEST: "CHEST", INVTYPE_ROBE: "CHEST", INVTYPE_WRIST: "WRIST", INVTYPE_HAND: "HANDS", INVTYPE_WAIST: "WAIST",
    INVTYPE_LEGS: "LEGS", INVTYPE_FEET: "FEET", INVTYPE_FINGER: "FINGER", INVTYPE_TRINKET: "TRINKET",
    INVTYPE_WEAPON: "MAIN_HAND", INVTYPE_2HWEAPON: "MAIN_HAND", INVTYPE_WEAPONMAINHAND: "MAIN_HAND",
    INVTYPE_WEAPONOFFHAND: "OFF_HAND", INVTYPE_SHIELD: "OFF_HAND", INVTYPE_HOLDABLE: "OFF_HAND",
    INVTYPE_RANGED: "RANGED", INVTYPE_RANGEDRIGHT: "RANGED", INVTYPE_THROWN: "RANGED", INVTYPE_RELIC: "RANGED" };
  var STATS = {
    enUS: { SPELL_POWER: "Spell Power", HEALING_POWER: "Healing", SPELL_CRIT: "Spell Crit", SPELL_HIT: "Spell Hit",
      HIT: "Hit", CRIT: "Crit", ATTACK_POWER: "Attack Power", RANGED_ATTACK_POWER: "Ranged AP", MP5: "MP5",
      INTELLECT: "Intellect", SPIRIT: "Spirit", STRENGTH: "Strength", AGILITY: "Agility", STAMINA: "Stamina",
      ARMOR: "Armor", DEFENSE: "Defense", DODGE: "Dodge", PARRY: "Parry", BLOCK_VALUE: "Block Value" },
    deDE: { SPELL_POWER: "Zaubermacht", HEALING_POWER: "Heilung", SPELL_CRIT: "Zauberkrit", SPELL_HIT: "Zaubertreffer",
      HIT: "Trefferwertung", CRIT: "Krit", ATTACK_POWER: "Angriffskraft", RANGED_ATTACK_POWER: "Distanz-AK", MP5: "MP5",
      INTELLECT: "Intelligenz", SPIRIT: "Willenskraft", STRENGTH: "Stärke", AGILITY: "Beweglichkeit", STAMINA: "Ausdauer",
      ARMOR: "Rüstung", DEFENSE: "Verteidigung", DODGE: "Ausweichen", PARRY: "Parieren", BLOCK_VALUE: "Blockwert" },
  };
  var ROLES = {
    enUS: { TANK: "Tank", HEALER: "Healer", DPS_MELEE: "Melee DPS", DPS_RANGED: "Ranged DPS", DPS_CASTER: "Caster DPS" },
    deDE: { TANK: "Tank", HEALER: "Heiler", DPS_MELEE: "Nahkampf-DPS", DPS_RANGED: "Fernkampf-DPS", DPS_CASTER: "Zauber-DPS" },
  };
  var PROF = {
    enUS: { ALCHEMY: "Alchemy", BLACKSMITHING: "Blacksmithing", ENCHANTING: "Enchanting", ENGINEERING: "Engineering",
      LEATHERWORKING: "Leatherworking", TAILORING: "Tailoring", JEWELCRAFTING: "Jewelcrafting", MINING: "Mining",
      COOKING: "Cooking", FIRST_AID: "First Aid", INSCRIPTION: "Inscription" },
    deDE: { ALCHEMY: "Alchemie", BLACKSMITHING: "Schmiedekunst", ENCHANTING: "Verzauberkunst", ENGINEERING: "Ingenieurskunst",
      LEATHERWORKING: "Lederverarbeitung", TAILORING: "Schneiderei", JEWELCRAFTING: "Juwelierskunst", MINING: "Bergbau",
      COOKING: "Kochkunst", FIRST_AID: "Erste Hilfe", INSCRIPTION: "Inschriftenkunde" },
  };
  var CLASS_COLORS = { WARRIOR: "#c69b6d", PALADIN: "#f48cba", HUNTER: "#aad372", ROGUE: "#fff468", PRIEST: "#ffffff",
    SHAMAN: "#0070dd", MAGE: "#3fc7eb", WARLOCK: "#8788ee", DRUID: "#ff7c0a" };
  var QUALITIES = ["POOR", "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY"];
  var RANK_ORDER = { BIS: 0, ALT: 1, EASY: 2 };

  function map(m, k) { return (m[lang] && m[lang][k]) || m.enUS[k] || humanize(k); }
  function humanize(k) { return String(k || "").toLowerCase().replace(/_/g, " ").replace(/\b\w/g, function (c) { return c.toUpperCase(); }); }
  function loc(o) { if (!o) return ""; if (typeof o === "string") return o; return o[lang] || o.enUS || ""; }
  function esc(s) {
    return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  }
  function wh(kind, id) {
    return "https://www.wowhead.com/forever/" + (lang === "deDE" ? "de/" : "") + kind + "=" + id;
  }
  function iconUrl(icon) { return "https://wow.zamimg.com/images/wow/icons/medium/" + icon + ".jpg"; }

  // ------------------------------------------------------------------ data helpers
  function boss(instKey, bossKey) {
    var inst = D.instances[instKey];
    if (!inst || !bossKey) return null;
    for (var i = 0; i < inst.bosses.length; i++) if (inst.bosses[i].key === bossKey) return inst.bosses[i];
    return null;
  }
  function className(key) {
    for (var i = 0; i < D.classes.length; i++) if (D.classes[i].key === key) return loc(D.classes[i].name);
    return humanize(key);
  }
  function gold(amount) {
    var c = Math.round(amount * 10000), g = Math.floor(c / 10000), s = Math.floor(c / 100) % 100, cc = c % 100;
    var parts = [];
    if (g) parts.push(g + "g");
    if (s) parts.push(s + "s");
    if (cc && !g) parts.push(cc + "c");
    return parts.join(" ") || "0c";
  }
  function cost(list) {
    return (list || []).map(function (c) {
      if (c.currency === "GOLD") return gold(c.amount);
      var cur = D.currencies[c.currency];
      return c.amount + " " + (cur ? loc(cur.name) : humanize(c.currency));
    }).join(" + ");
  }
  function questLink(key) {
    var q = D.quests[key];
    if (!q) return esc(humanize(key));
    var n = esc(loc(q.name));
    return q.questId ? '<a href="' + wh("quest", q.questId) + '">' + n + "</a>" : n;
  }
  function npcLink(key) {
    var n = D.npcs[key];
    if (!n) return esc(humanize(key));
    var s = esc(loc(n.name));
    return n.npcId ? '<a href="' + wh("npc", n.npcId) + '">' + s + "</a>" : s;
  }
  function instLink(key) {
    var inst = D.instances[key];
    return '<a href="#/instance/' + encodeURIComponent(key) + '">' + esc(inst ? loc(inst.name) : humanize(key)) + "</a>";
  }
  function sourceHtml(src) {
    var out = "";
    switch (src.type) {
      case "drop": {
        var b = boss(src.instance, src.boss);
        out = (b ? esc(loc(b.name)) + " – " : "") + instLink(src.instance);
        if (src.dropChance != null) out += " (" + src.dropChance + "%)";
        break;
      }
      case "quest": out = t("quest") + ": " + questLink(src.quest) + (src.choice ? " (" + t("choice") + ")" : ""); break;
      case "vendor": out = t("vendor") + ": " + npcLink(src.npc) + (src.cost ? " – " + esc(cost(src.cost)) : ""); break;
      case "craft":
        out = t("craft") + ": " + esc(map(PROF, src.profession)) + (src.skill ? " (" + src.skill + ")" : "");
        if (src.recipe && src.recipe.itemId) out += ' – <a href="' + wh("item", src.recipe.itemId) + '">' + esc(loc(src.recipe.name) || "recipe") + "</a>";
        break;
      case "world": out = src.auctionHouse ? t("ah") : t("world") + (src.zone ? ": " + esc(loc(src.zone)) : ""); break;
      case "trainer": out = t("trainer") + ": " + esc(map(PROF, src.profession)); break;
      default: out = esc(loc(src.text) || humanize(src.type));
    }
    var req = src.requires || {};
    if (req.side) out += " · " + t(req.side.toLowerCase());
    if (src.note) out += " · " + esc(loc(src.note));
    return out;
  }
  function iconHtml(item) {
    var q = item ? "q-" + item.quality : "";
    if (item && item.icon) return '<span class="icon ' + q + '" style="background-image:url(' + iconUrl(item.icon) + ')"></span>';
    return '<span class="icon none ' + q + '"></span>';
  }
  function itemRow(id, extra) {
    var it = D.items[id];
    extra = extra || {};
    if (!it) return '<div class="item pending">' + iconHtml(null) + '<div><div class="title">#' + esc(id) + "</div></div></div>";
    var all = (it.sources || []).slice();
    if (extra.instance) all.sort(function (a, b) { return (b.instance === extra.instance) - (a.instance === extra.instance); });
    var srcs = all.slice(0, 3).map(sourceHtml).join("<br>") + (all.length > 3 ? ' <span class="muted">+' + (all.length - 3) + "</span>" : "");
    var meta = [];
    if (it.itemLevel) meta.push(t("itemLevel") + " " + it.itemLevel);
    if (it.requiredLevel) meta.push(t("reqLevel") + " " + it.requiredLevel);
    return '<div class="item">' + iconHtml(it) +
      '<div><div class="title">' + (extra.rank ? '<span class="badge ' + extra.rank + '">' + extra.rank + "</span> " : "") +
      '<a class="q-' + esc(it.quality) + '" href="' + wh("item", id) + '">' + esc(loc(it.name)) + "</a>" +
      (it.verified ? ' <span class="badge ok" title="' + t("verified") + '">✓</span>' : "") + "</div>" +
      (extra.note ? '<div class="sub">' + esc(loc(extra.note)) + "</div>" : "") +
      '<div class="sub">' + (srcs || "") + "</div></div>" +
      '<div class="meta">' + meta.join(" · ") + "</div></div>";
  }

  // ------------------------------------------------------------------ views
  function viewHome() {
    var h = '<section class="hero"><img src="img/logo-512.png" alt="BiS Journey logo">' +
      "<div><h1>BiS Journey</h1><p>" + esc(t("tagline")) + '</p><p class="muted">' + esc(t("intro")) + "</p>" +
      '<a class="btn" href="' + REPO + '/releases/latest">⬇ ' + esc(t("dl")) + '</a><a class="btn" href="' + REPO + '">' + esc(t("src")) + "</a></div></section>";
    h += '<section class="features">' + [1, 2, 3, 4].map(function (i) {
      return '<div class="card"><h3>' + esc(t("f" + i + "t")) + "</h3><p>" + esc(t("f" + i)) + "</p></div>";
    }).join("") + "</section>";
    h += "<h2>" + esc(t("chooseBuild")) + '</h2><section class="classes">';
    D.classes.forEach(function (c) {
      h += '<div class="card class-card" style="--cc:' + (CLASS_COLORS[c.key] || "") + '"><h3>' + esc(loc(c.name)) + "</h3><ul>";
      (c.builds || []).forEach(function (bk) {
        var b = D.builds[bk];
        if (!b) return;
        h += '<li><a href="#/build/' + bk + '"><span>' + esc(loc(b.name)) + '</span><span class="muted">' + esc(map(ROLES, b.role)) + "</span></a></li>";
      });
      h += "</ul></div>";
    });
    return h + "</section>";
  }

  function viewBuild(key, phaseKey) {
    var b = D.builds[key];
    if (!b) return "<p>" + t("notFound") + "</p>";
    var cls = D.classes.filter(function (c) { return c.key === b.class; })[0];
    var phases = D.phases.filter(function (p) { return b.phases && b.phases[p.key]; });
    var ph = phaseKey && b.phases[phaseKey] ? phaseKey : (phases[0] && phases[0].key);
    var h = '<div class="crumbs"><a href="#/">' + t("navBuilds") + "</a> › " + esc(cls ? loc(cls.name) : b.class) + "</div>";
    h += '<h1 style="color:' + (CLASS_COLORS[b.class] || "") + '">' + esc(loc(b.name)) + " " + esc(cls ? loc(cls.name) : "") +
      ' <span class="badge">' + esc(map(ROLES, b.role)) + '</span> <span class="badge">' + esc(b.status) + "</span></h1>";
    if (b.statPriority && b.statPriority.length) {
      h += '<div class="chips"><strong>' + t("statPrio") + ":</strong> " + b.statPriority.map(function (s) {
        return '<span class="chip">' + esc(map(STATS, s)) + "</span>";
      }).join('<span class="sep">›</span>') + "</div>";
    }
    h += '<div class="tabs">' + phases.map(function (p) {
      return '<a href="#/build/' + key + "/" + p.key + '"' + (p.key === ph ? ' class="active"' : "") + ">" + esc(loc(p.name)) + "</a>";
    }).join("") + "</div>";
    if (b.status === "DRAFT" || b.status === "STUB") h += '<div class="note">' + esc(t("draftNote")) + "</div>";
    h += '<label class="switch"><input type="checkbox" id="altsToggle"' + (showAlts ? " checked" : "") +
      '><span class="track" aria-hidden="true"></span>' + esc(t("showAlts")) + "</label>";
    var phase = ph ? b.phases[ph] : null;
    if (phase && phase.note) h += '<div class="note">' + esc(loc(phase.note)) + "</div>";
    var slots = (phase && phase.slots) || {};
    var pending = (phase && phase.pending) || [];
    var any = false;
    h += '<div class="slots">';
    SLOTS.forEach(function (s) {
      var entries = (slots[s] || []).slice().sort(function (a, c) { return RANK_ORDER[a.rank] - RANK_ORDER[c.rank]; });
      var pend = pending.filter(function (p) { return p.slot === s; });
      if (!entries.length && !pend.length) return;
      any = true;
      h += '<div class="slot"><div class="name">' + esc(map(SLOT_NAMES, s)) + '</div><div class="list">';
      var rows = entries.map(function (e) { return { bis: e.rank === "BIS", html: itemRow(e.item, e) }; })
        .concat(pend.map(function (p) { return { bis: p.rank === "BIS", html: pendingRow(p) }; }));
      // Hidden mode keeps the BiS rows; a slot without any BiS row shows everything rather than nothing.
      var hideAlts = !showAlts && rows.some(function (x) { return x.bis; });
      var alts = hideAlts ? rows.filter(function (x) { return !x.bis; }) : [];
      rows.forEach(function (x) { if (!hideAlts || x.bis) h += x.html; });
      if (alts.length) {
        h += '<details class="alts"><summary>+' + alts.length + " " + esc(t(alts.length === 1 ? "altsOne" : "altsMany")) +
          '</summary><div class="list">' + alts.map(function (x) { return x.html; }).join("") + "</div></details>";
      }
      h += "</div></div>";
    });
    h += "</div>";
    if (!any) h += '<p class="muted">' + t("noItems") + "</p>";
    if (b.enchants && b.enchants.length) {
      h += "<h2>" + t("enchants") + '</h2><table class="list">' + b.enchants.map(function (e) {
        return "<tr><td>" + esc(map(SLOT_NAMES, e.slot)) + "</td><td>" +
          (e.spellId ? '<a href="' + wh("spell", e.spellId) + '">' + esc(loc(e.name)) + "</a>" : esc(loc(e.name))) + "</td></tr>";
      }).join("") + "</table>";
    }
    if (b.route && b.route.length) h += "<h2>" + t("route") + '</h2><ol class="route">' + b.route.map(stepHtml).join("") + "</ol>";
    var srcs = (b.meta && b.meta.sources) || [];
    if (srcs.length) {
      h += "<h3>" + t("sources") + '</h3><p class="sources">' + srcs.map(function (s) {
        return '<a href="' + esc(s.url) + '" rel="noopener">' + esc(s.name) + "</a>";
      }).join("") + "</p>";
    }
    return h;
  }

  function pendingRow(p) {
    return '<div class="item pending">' + iconHtml(null) + '<div><div class="title"><span class="badge ' + esc(p.rank) + '">' +
      esc(p.rank) + "</span> " + esc(loc(p.name)) + ' <span class="muted">(' + t("pending") + ')</span></div><div class="sub">' +
      esc(loc(p.sourceText)) + "</div></div></div>";
  }

  function stepHtml(s) {
    var txt;
    switch (s.type) {
      case "QUEST": txt = t("quest") + ": " + questLink(s.quest); break;
      case "INSTANCE": txt = instLink(s.instance); break;
      case "REPUTATION": txt = esc(D.factions[s.faction] ? loc(D.factions[s.faction].name) : humanize(s.faction)) + (s.standing ? " – " + esc(humanize(s.standing)) : ""); break;
      case "PROFESSION": txt = esc(map(PROF, s.profession)) + (s.skill ? " " + s.skill : ""); break;
      case "CURRENCY": txt = esc(cost([{ currency: s.currency, amount: s.amount }])); break;
      case "LEVEL": txt = t("level") + " " + s.level; break;
      case "ITEM": txt = D.items[s.item] ? '<a href="' + wh("item", s.item) + '">' + esc(loc(D.items[s.item].name)) + "</a>" : "#" + s.item; break;
      case "ROUTE": {
        var r = D.routes[s.route];
        txt = r ? "<strong>" + esc(loc(r.name)) + "</strong>" + (r.steps ? '<ol class="route">' + r.steps.map(stepHtml).join("") + "</ol>" : "") : esc(humanize(s.route));
        break;
      }
      default: txt = esc(loc(s.text));
    }
    if (s.text && s.type !== "TASK") txt += " – " + esc(loc(s.text));
    if (s.optional) txt += ' <span class="badge">' + t("optional") + "</span>";
    if (s.note) txt += '<div class="muted">' + esc(loc(s.note)) + "</div>";
    return "<li>" + txt + "</li>";
  }

  function viewInstances() {
    var h = "<h1>" + t("instancesTitle") + "</h1>";
    var seen = {};
    function table(keys) {
      return '<table class="list"><tr><th>' + t("name") + "</th><th>" + t("zone") + "</th><th>" + t("level") + "</th><th>" +
        t("bosses") + "</th><th>" + t("loot") + "</th></tr>" + keys.map(function (k) {
          var i = D.instances[k];
          if (!i) return "";
          seen[k] = 1;
          var n = 0, lt = D.loot[k] || {};
          for (var b in lt) n += lt[b].length;
          return "<tr><td>" + instLink(k) + ' <span class="muted">' + (i.type === "RAID" ? t("raid") : t("dungeon")) +
            (i.size ? " · " + i.size : "") + "</span></td><td>" + esc(loc(i.zone)) + "</td><td>" + (i.minLevel || "") +
            "</td><td>" + i.bosses.length + "</td><td>" + n + "</td></tr>";
        }).join("") + "</table>";
    }
    D.phases.forEach(function (p) {
      if (!p.instances || !p.instances.length) return;
      h += "<h2>" + esc(loc(p.name)) + "</h2>" + table(p.instances);
    });
    var rest = Object.keys(D.instances).filter(function (k) { return !seen[k]; })
      .sort(function (a, b) { return (D.instances[a].minLevel || 0) - (D.instances[b].minLevel || 0); });
    if (rest.length) h += "<h2>" + (lang === "deDE" ? "Weitere" : "Other") + "</h2>" + table(rest);
    return h;
  }

  function viewInstance(key) {
    var inst = D.instances[key];
    if (!inst) return "<p>" + t("notFound") + "</p>";
    var lt = D.loot[key] || {};
    var h = '<div class="crumbs"><a href="#/instances">' + t("navInstances") + "</a></div><h1>" + esc(loc(inst.name)) + "</h1>";
    h += '<p class="muted">' + (inst.type === "RAID" ? t("raid") : t("dungeon")) + (inst.size ? " · " + inst.size + " " + t("players") : "") +
      " · " + esc(loc(inst.zone)) + (inst.minLevel ? " · " + t("level") + " " + inst.minLevel + "+" : "") + "</p>";
    var wings = {};
    (inst.wings || []).forEach(function (w) { wings[w.key] = loc(w.name); });
    var lastWing = null;
    inst.bosses.forEach(function (b) {
      if (b.wing && b.wing !== lastWing) { h += "<h2>" + esc(wings[b.wing] || b.wing) + "</h2>"; lastWing = b.wing; }
      var ids = lt[b.key] || [];
      h += '<div class="card boss"><h3><span>' + (b.npcId ? '<a href="' + wh("npc", b.npcId) + '">' + esc(loc(b.name)) + "</a>" : esc(loc(b.name))) +
        '</span><span class="muted">' + ids.length + " " + t("loot") + "</span></h3>" + lootList(ids, key) + "</div>";
    });
    if (lt[""] && lt[""].length) h += '<div class="card boss"><h3>' + t("trash") + "</h3>" + lootList(lt[""], key) + "</div>";
    return h;
  }
  function lootList(ids, instKey) {
    return '<div class="list">' + ids.slice().sort(function (a, b) {
      var x = D.items[a], y = D.items[b];
      return QUALITIES.indexOf(y.quality) - QUALITIES.indexOf(x.quality) || (y.itemLevel || 0) - (x.itemLevel || 0);
    }).map(function (id) { return itemRow(id, { instance: instKey }); }).join("") + "</div>";
  }

  function viewQuests(q) {
    var rewards = {};
    Object.keys(D.items).forEach(function (id) {
      (D.items[id].sources || []).forEach(function (s) {
        if (s.type === "quest" && s.quest) (rewards[s.quest] = rewards[s.quest] || []).push(id);
      });
    });
    var needle = (q || "").toLowerCase();
    var keys = Object.keys(D.quests).filter(function (k) {
      return !needle || loc(D.quests[k].name).toLowerCase().indexOf(needle) >= 0 || loc(D.quests[k].zone).toLowerCase().indexOf(needle) >= 0;
    }).sort(function (a, b) { return loc(D.quests[a].name).localeCompare(loc(D.quests[b].name)); });
    var h = "<h1>" + t("questsTitle") + '</h1><div class="filters"><input type="search" id="qf" placeholder="' + t("search") +
      '…" value="' + esc(q || "") + '"></div><table class="list"><tr><th>' + t("name") + "</th><th>" + t("zone") + "</th><th>" +
      t("level") + "</th><th>" + t("rewards") + "</th></tr>";
    keys.forEach(function (k) {
      var x = D.quests[k];
      h += "<tr><td>" + questLink(k) + (x.giver ? '<div class="muted">' + npcLink(x.giver) + "</div>" : "") +
        (x.note ? '<div class="muted">' + esc(loc(x.note)) + "</div>" : "") + "</td><td>" + esc(loc(x.zone)) + "</td><td>" +
        (x.level || "") + "</td><td>" + (rewards[k] || []).map(function (id) {
          var it = D.items[id];
          return '<a class="q-' + esc(it.quality) + '" href="' + wh("item", id) + '">' + esc(loc(it.name)) + "</a>";
        }).join("<br>") + "</td></tr>";
    });
    return h + "</table>";
  }

  function viewItems(params) {
    var q = (params.q || "").toLowerCase(), slot = params.slot || "", qual = params.quality || "";
    var usedIn = {};
    Object.keys(D.builds).forEach(function (bk) {
      var b = D.builds[bk];
      Object.keys(b.phases || {}).forEach(function (p) {
        var slots = b.phases[p].slots || {};
        Object.keys(slots).forEach(function (s) { slots[s].forEach(function (e) { (usedIn[e.item] = usedIn[e.item] || {})[bk] = e.rank; }); });
      });
    });
    var ids = Object.keys(D.items).filter(function (id) {
      var it = D.items[id];
      if (!it.equipLoc) return false;
      if (slot && EQUIP_SLOT[it.equipLoc] !== slot) return false;
      if (qual && it.quality !== qual) return false;
      if (q && loc(it.name).toLowerCase().indexOf(q) < 0 && (it.name.enUS || "").toLowerCase().indexOf(q) < 0 && id !== q) return false;
      return true;
    }).sort(function (a, b) {
      return (usedIn[b] ? 1 : 0) - (usedIn[a] ? 1 : 0) || (D.items[b].itemLevel || 0) - (D.items[a].itemLevel || 0);
    });
    var h = "<h1>" + t("itemsTitle") + '</h1><div class="filters"><input type="search" id="iq" placeholder="' + t("search") + '…" value="' +
      esc(params.q || "") + '"><select id="islot"><option value="">' + t("allSlots") + "</option>" + SLOTS.map(function (s) {
        return '<option value="' + s + '"' + (s === slot ? " selected" : "") + ">" + esc(map(SLOT_NAMES, s)) + "</option>";
      }).join("") + '</select><select id="iqual"><option value="">' + t("allQualities") + "</option>" + QUALITIES.slice(2).map(function (x) {
        return '<option value="' + x + '"' + (x === qual ? " selected" : "") + ">" + humanize(x) + "</option>";
      }).join("") + "</select></div>";
    var shown = ids.slice(0, 200);
    h += '<p class="muted">' + ids.length + " " + t("results") + (ids.length > shown.length ? " – " + t("showing") + " " + shown.length : "") + '</p><div class="list">';
    shown.forEach(function (id) {
      var u = usedIn[id];
      var note = u ? { enUS: t("usedIn") + ": " + Object.keys(u).map(function (bk) {
        return loc(D.builds[bk].name) + " " + className(D.builds[bk].class) + " (" + u[bk] + ")";
      }).join(", ") } : null;
      h += itemRow(id, { note: note });
    });
    return h + "</div>";
  }

  // ------------------------------------------------------------------ router
  function parseHash() {
    var raw = location.hash.replace(/^#\/?/, "");
    var qi = raw.indexOf("?"), path = qi >= 0 ? raw.slice(0, qi) : raw, params = {};
    if (qi >= 0) raw.slice(qi + 1).split("&").forEach(function (kv) {
      var p = kv.split("="); if (p[0]) params[decodeURIComponent(p[0])] = decodeURIComponent((p[1] || "").replace(/\+/g, " "));
    });
    return { parts: path.split("/").filter(Boolean).map(decodeURIComponent), params: params };
  }
  function setQuery(base, params) {
    var qs = Object.keys(params).filter(function (k) { return params[k]; })
      .map(function (k) { return encodeURIComponent(k) + "=" + encodeURIComponent(params[k]); }).join("&");
    history.replaceState(null, "", "#/" + base + (qs ? "?" + qs : ""));
    render(true);
  }
  function render(keepFocus) {
    var r = parseHash(), p = r.parts, nav = p[0] || "home", html;
    if (p[0] === "build") { html = viewBuild(p[1], p[2]); nav = "home"; }
    else if (p[0] === "instances") html = viewInstances();
    else if (p[0] === "instance") { html = viewInstance(p[1]); nav = "instances"; }
    else if (p[0] === "quests") html = viewQuests(r.params.q);
    else if (p[0] === "items") html = viewItems(r.params);
    else html = viewHome();
    var focused = keepFocus && document.activeElement && document.activeElement.id;
    var caret = focused && document.activeElement.selectionStart;
    app.innerHTML = html;
    document.querySelectorAll("[data-nav]").forEach(function (a) { a.classList.toggle("active", a.getAttribute("data-nav") === nav); });
    if (focused && document.getElementById(focused)) {
      var el = document.getElementById(focused); el.focus();
      if (caret != null && el.setSelectionRange) try { el.setSelectionRange(caret, caret); } catch (e) { /* select */ }
    } else if (!keepFocus) window.scrollTo(0, 0);
    bindView(r);
    if (window.$WowheadPower && window.$WowheadPower.refreshLinks) window.$WowheadPower.refreshLinks();
  }
  function bindView(r) {
    var at = document.getElementById("altsToggle");
    if (at) at.addEventListener("change", function () {
      showAlts = at.checked; localStorage.setItem("bisj-alts", showAlts ? "1" : "0"); render(true);
    });
    var qf = document.getElementById("qf");
    if (qf) qf.addEventListener("input", function () { setQuery("quests", { q: qf.value }); });
    var iq = document.getElementById("iq"), is = document.getElementById("islot"), iqual = document.getElementById("iqual");
    if (iq) {
      var upd = function () { setQuery("items", { q: iq.value, slot: is.value, quality: iqual.value }); };
      iq.addEventListener("input", upd); is.addEventListener("change", upd); iqual.addEventListener("change", upd);
    }
  }
  function applyLang() {
    document.documentElement.lang = lang === "deDE" ? "de" : "en";
    document.querySelectorAll("[data-l]").forEach(function (el) { el.textContent = t(el.getAttribute("data-l")); });
    document.querySelectorAll("[data-lp]").forEach(function (el) { el.placeholder = t(el.getAttribute("data-lp")); });
    document.querySelectorAll("[data-lang]").forEach(function (b) { b.classList.toggle("on", b.getAttribute("data-lang") === lang); });
  }

  document.querySelectorAll("[data-lang]").forEach(function (b) {
    b.addEventListener("click", function () {
      lang = b.getAttribute("data-lang"); localStorage.setItem("bisj-lang", lang); applyLang(); if (D) render(true);
    });
  });
  document.getElementById("search").addEventListener("submit", function (e) {
    e.preventDefault();
    location.hash = "#/items?q=" + encodeURIComponent(document.getElementById("q").value);
  });
  window.addEventListener("hashchange", function () { render(false); });
  applyLang();
  fetch("data.json").then(function (r) { return r.json(); }).then(function (d) {
    D = d;
    document.getElementById("version").textContent = "data " + d.version + " · " + Object.keys(d.items).length + " items · " +
      Object.keys(d.builds).length + " builds";
    render(false);
  }).catch(function (e) { app.innerHTML = '<p class="loading">Could not load data.json: ' + esc(e.message) + "</p>"; });
})();
