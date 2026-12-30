"""Calcule un modèle pour l'atelier (live.py), sans fenêtre : blender -b --python ouvrier.py -- modèle numéro [--tout]
Après chaque étape, dépose ce qui est visible dans build/maillage/etapes/<numéro>_<étape>.blend, puis l'annonce dans <numéro>.txt."""
import ctypes
import importlib
import os
import signal
import sys
import traceback

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy

STAGES = os.path.join(HERE, "..", "..", "build", "maillage", "etapes")


def recipe(name):
    """Fonction qui construit le modèle, et vrai si sa recette est suivie par empreinte.py."""
    import retopo
    if name.endswith("_assis"):
        return lambda: importlib.import_module("pilotes").build(name.removesuffix("_assis")), False
    if name in retopo.MODELS or (name.startswith("roue_") and "kart_" + name[5:] in retopo.MODELS):  # Modèle déposé dans sources/.
        return lambda: retopo.build(name), False
    own = os.path.exists(os.path.join(HERE, name + ".py"))
    module = importlib.import_module(name if own else "riviera")
    return module.build if own else module.MODELS[name], True


def main(name, number, everything):
    count = 0
    told = open(os.path.join(STAGES, number + ".txt"), "a", buffering=1)

    def tell(kind, text, shown=False):
        nonlocal count
        path = ""
        if shown:
            count += 1
            path = "%s_%d.blend" % (number, count)
            things = {thing for thing in bpy.context.scene.objects if thing.visible_get()}
            bpy.data.libraries.write(os.path.join(STAGES, path), things, path_remap="ABSOLUTE")
        told.write("\t".join((kind, path, text.replace("\n", "\\n"))) + "\n")
    try:
        import empreinte
        import studio
        make, tracked = recipe(name)
        if tracked and not everything and empreinte.fresh(name, make, studio.FOLDER):
            return tell("saute", "inchangé : " + name)
        studio.clear()
        for text in make():
            tell("etape", text, True)
        if tracked:
            empreinte.note(name, make)
        tell("fini", "")
    except Exception:
        tell("erreur", traceback.format_exc())


if __name__ == "__main__":
    ctypes.CDLL(None).prctl(1, signal.SIGTERM)  # S'arrête avec la fenêtre de l'atelier.
    os.nice(3)  # La fenêtre passe d'abord : elle doit toujours répondre.
    words = sys.argv[sys.argv.index("--") + 1:]
    main(words[0], words[1], "--tout" in words)
