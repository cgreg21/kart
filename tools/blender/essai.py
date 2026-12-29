"""Essai à blanc avant une longue file : construit cages et matières sans rien cuire ni écrire, environ une seconde par modèle.
Usage : build.sh --essai [modèles…]"""
import os
import sys
import traceback

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import riviera
import studio

wrong = []
for name in sys.argv[sys.argv.index("--") + 1:] or list(riviera.MODELS):
    studio.clear()
    riviera.M.SCALE = 20.0
    try:
        makers = riviera.MODELS[name]().gi_frame.f_locals["makers"]
        print("ESSAI %s : %d triangles" % (name, sum(len(face.vertices) - 2 for make in makers for face in make().low.data.polygons)), flush=True)
    except Exception:
        wrong.append(name)
        print("ESSAI %s : ERREUR\n%s" % (name, traceback.format_exc()), flush=True)
sys.exit(1 if wrong else 0)
