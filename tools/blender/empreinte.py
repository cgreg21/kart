"""Reconnaît les modèles dont la recette n'a pas changé depuis leur dernière cuisson : l'atelier les saute.
L'empreinte couvre la fonction du modèle et, de proche en proche, toutes celles de l'atelier qu'elle appelle, avec leurs constantes.
Un changement de studio.py (la cuisson elle-même) ne périme rien : pour tout refaire, passer --tout."""
import hashlib
import inspect
import json
import os
import types

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
STORE = os.path.join(HERE, "empreintes.json")
ENGINE = {"studio.py", "rangement.py"}


def _codes(code):
    yield code
    for part in code.co_consts:
        if isinstance(part, types.CodeType):
            yield from _codes(part)


def _ours(thing):
    if not isinstance(thing, (types.FunctionType, type)):
        return False
    try:
        path = inspect.getsourcefile(thing) or ""
    except TypeError:
        return False
    return os.path.dirname(os.path.abspath(path)) == HERE and os.path.basename(path) not in ENGINE


def signature(function):
    seen, text = set(), []

    def visit(thing):
        if id(thing) in seen:
            return
        seen.add(id(thing))
        text.append(inspect.getsource(thing))
        functions = [thing] if isinstance(thing, types.FunctionType) else [f for f in vars(thing).values() if isinstance(f, types.FunctionType)]
        for f in functions:
            names = sorted({name for code in _codes(f.__code__) for name in code.co_names})
            spaces = [f.__globals__] + [vars(m) for name in names for m in [f.__globals__.get(name)] if isinstance(m, types.ModuleType) and os.path.dirname(getattr(m, "__file__", "") or "") == HERE]
            for name in names:
                for space in spaces:
                    found = space.get(name)
                    if _ours(found):
                        visit(found)
                    elif isinstance(found, (int, float, str, tuple, list, np.ndarray)) and name != "SCALE":
                        text.append("%s=%r" % (name, found))
    visit(function)
    return hashlib.sha1("\n".join(text).encode()).hexdigest()[:16]


def _all():
    return json.load(open(STORE)) if os.path.exists(STORE) else {}


def fresh(name, function, folder):
    """Vrai si le modèle est déjà cuit avec cette recette."""
    return _all().get(name) == signature(function) and os.path.exists(os.path.join(folder, name + ".glb"))


def note(name, function):
    known = _all()
    known[name] = signature(function)
    with open(STORE, "w") as out:
        json.dump(known, out, indent=1, sort_keys=True)
