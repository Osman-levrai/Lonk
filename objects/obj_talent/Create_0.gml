// obj_talent — coquille générique d'un talent.
// La configuration vient de talents.json via talent_create() (scr_talents).

owner = noone;
talent_id = "";
nom = { fr: "", eng: "", jap: "" };
description = { fr: "", eng: "", jap: "" };

// Mode 1 (legacy) : handlers directs par hook
hook_handlers = {};

// Mode 3 (data-driven) : effets déclaratifs par hook, lus par __talent_on_hook
effets_par_hook = {};
