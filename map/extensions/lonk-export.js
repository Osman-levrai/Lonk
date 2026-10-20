/* Enregistrement de a.tmx : réécrit rooms/test/test.tmj.
   Le .yy n'est pas touché ici : l'export GameMaker reste celui choisi dans Tiled.
   Le projet charge ce dossier (extensionsPath). */
(function () {
    if (!tiled.assetAboutToBeSaved || !tiled.assetAboutToBeSaved.connect) return;
    var enCours = false;
    function parentDir(p) {
        var s = String(p).replace(/\\/g, "/");
        var i = s.lastIndexOf("/");
        return i > 0 ? s.substring(0, i) : s;
    }
    tiled.assetAboutToBeSaved.connect(function (asset) {
        if (enCours || !asset || !asset.isTileMap || !asset.fileName) return;
        var src = String(asset.fileName).replace(/\\/g, "/");
        var base = src.substring(src.lastIndexOf("/") + 1).toLowerCase();
        if (base !== "a.tmx" && base !== "test.tmx") return;
        enCours = true;
        try {
            var projet = parentDir(parentDir(parentDir(src)));
            var outDir = projet + "/rooms/test";
            var json = tiled.mapFormat("json");
            if (json && json.write) json.write(asset, outDir + "/test.tmj");
            else tiled.log("Lonk : format json introuvable.");
        } catch (e) {
            tiled.log("Lonk export : " + e);
        }
        enCours = false;
    });
})();
