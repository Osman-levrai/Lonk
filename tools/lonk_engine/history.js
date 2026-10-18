/* Lonk Engine — Undo / Redo */
"use strict";

const History = {
  stacks: {},

  _stack(file) {
    if (!this.stacks[file]) this.stacks[file] = { past: [], future: [] };
    return this.stacks[file];
  },

  seed(file) {
    this.stacks[file] = { past: [], future: [] };
    UI?.updateHistoryUI?.();
  },

  seedAll() {
    for (const f of Core.DATA_FILES) this.seed(f);
  },

  /** Enregistre l'état actuel AVANT une modification */
  record(file) {
    if (!Core.files[file]?.data) return;
    const json = JSON.stringify(Core.files[file].data);
    const s = this._stack(file);
    s.future = [];
    if (s.past.length && s.past[s.past.length - 1] === json) return;
    s.past.push(json);
    if (s.past.length > 80) s.past.shift();
    UI?.updateHistoryUI?.();
  },

  undo(file) {
    const s = this._stack(file);
    if (!s.past.length) return false;
    s.future.push(JSON.stringify(Core.files[file].data));
    Core.files[file].data = JSON.parse(s.past.pop());
    Core.refreshAfterHistory(file);
    UI?.updateHistoryUI?.();
    UI?.toast?.("Annulé", "info");
    return true;
  },

  redo(file) {
    const s = this._stack(file);
    if (!s.future.length) return false;
    s.past.push(JSON.stringify(Core.files[file].data));
    Core.files[file].data = JSON.parse(s.future.pop());
    Core.refreshAfterHistory(file);
    UI?.updateHistoryUI?.();
    UI?.toast?.("Rétabli", "info");
    return true;
  },

  canUndo(file) { return (this._stack(file).past.length > 0); },
  canRedo(file) { return (this._stack(file).future.length > 0); },

  activeFile() {
    if (UI.currentView === "rooms") return "zones.json";
    if (UI.currentView === "formule" && FormuleStudio.lastFile) return FormuleStudio.lastFile;
    if (UI.currentView === "registre") return "aventure.json";
    if (UI.currentView === "evolution") return "creatures.json";
    return Core.dataFile;
  },
};
