#!/usr/bin/env python3
"""Fabrique les icônes et les images de la fiche Google Play.

    flutter test --update-goldens outils/captures_test.dart
    python3 outils/images.py

Tout part de docs/google-play/icone.svg. Demande Pillow et Chromium,
dont le chemin peut se donner dans la variable CHROMIUM.
"""
import base64
import os
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image

MOBILE = Path(__file__).resolve().parent.parent
FICHE = MOBILE.parent / "docs/google-play"
RES = MOBILE / "android/app/src/main/res"
POLICES = Path(
    os.path.realpath(shutil.which("flutter") or "/opt/flutter/bin/flutter")
).parent / "cache/artifacts/material_fonts"

CHROMIUM = os.environ.get("CHROMIUM") or shutil.which("chromium") or "/opt/pw-browsers/chromium"

SVG = (FICHE / "icone.svg").read_text()
NS = "{http://www.w3.org/2000/svg}"
GROUPES = {g.get("id"): g.findall(NS + "path") for g in ET.fromstring(SVG)}

VECTEUR = """<?xml version="1.0" encoding="utf-8"?>
<!-- Fabriqué par mobile/outils/images.py : ne pas modifier à la main. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
{}
</vector>
"""


def chemin(couleur, trace, marge="    "):
    return (
        f'{marge}<path\n{marge}    android:fillColor="{couleur}"\n'
        f'{marge}    android:pathData="{trace}"/>'
    )


def vecteur(nom, contenu):
    (RES / f"drawable/{nom}.xml").write_text(VECTEUR.format("\n".join(contenu)))


def android():
    for groupe, nom in [("fond", "ic_launcher_fond"), ("piece", "ic_launcher_piece")]:
        vecteur(nom, [chemin(p.get("fill"), p.get("d")) for p in GROUPES[groupe]])

    # Une seule couleur, choisie par le téléphone : un cercle et la famille.
    _, _, tetes, corps, contour, centre = [p.get("d") for p in GROUPES["piece"]]
    vecteur(
        "ic_launcher_monochrome",
        [
            "    <path\n"
            '        android:strokeColor="#FFFFFFFF"\n'
            '        android:strokeWidth="3"\n'
            '        android:pathData="M54,27.5a26.5,26.5 0 1 0 0,53a26.5,26.5 0 1 0 0,-53z"/>',
            chemin("#FFFFFFFF", tetes + " " + centre),
            # Les côtés s'arrêtent au bord de la personne du milieu.
            "    <group>\n"
            f'        <clip-path android:pathData="M0,0v108h108v-108z {contour}"/>\n'
            + chemin("#FFFFFFFF", corps, "        ")
            + "\n    </group>",
        ],
    )
    (RES / "mipmap-anydpi-v26/ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_fond"/>\n'
        '    <foreground android:drawable="@drawable/ic_launcher_piece"/>\n'
        '    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>\n'
        "</adaptive-icon>\n"
    )


def dessin(cadre):
    return re.sub(r'viewBox="[^"]*"', f'viewBox="{cadre}" width="100%" height="100%"', SVG)


BANNIERE = """
<style>
@font-face {{ font-family: R; src: url(data:font/ttf;base64,{gras}); font-weight: 700 }}
@font-face {{ font-family: R; src: url(data:font/ttf;base64,{normal}); font-weight: 400 }}
body {{ margin: 0; width: 1024px; height: 500px; background: #6A1232; color: #fff;
  font-family: R; position: relative; overflow: hidden }}
.b {{ position: absolute; height: 34px }}
</style>
{bandes}
<div style="position:absolute;left:70px;top:82px;width:336px;height:336px">{piece}</div>
<div style="position:absolute;left:460px;top:148px;font-size:104px;font-weight:700">Cotifam</div>
<div style="position:absolute;left:464px;top:276px;font-size:35px;line-height:1.3">
Les cotisations de la famille,<br>claires pour tous</div>
"""


PHRASES = {
    "1-accueil": "Qui a payé ?<br>Combien reste-t-il ?",
    "2-membres": "À jour, en avance<br>ou en retard : tout se voit",
    "3-paiement": "Colle le SMS de dépôt,<br>vérifie, c’est noté",
    "4-cagnotte": "Une cagnotte<br>pour chaque événement",
    "5-tableau": "Le point pour le groupe,<br>sans citer les retards",
    "6-rappel": "Le rappel de chacun<br>est déjà écrit",
}

# L'écran dépasse en bas : ses textes restent assez grands pour être lus.
CAPTURE = """
<style>
@font-face {{ font-family: R; src: url(data:font/ttf;base64,{gras}); font-weight: 700 }}
body {{ margin: 0; width: 1080px; height: 1920px; background: #6A1232; color: #fff;
  font: 700 74px/1.22 R; position: relative; overflow: hidden }}
.b {{ position: absolute; top: 0; height: 34px }}
p {{ position: absolute; top: 34px; left: 60px; right: 60px; height: 346px; margin: 0;
  display: flex; align-items: center; justify-content: center; text-align: center }}
img {{ position: absolute; top: 380px; left: 78px; width: 900px; border: 12px solid #2A0D17;
  border-radius: 60px 60px 0 0; box-shadow: 0 0 0 3px #D98A9F }}
</style>
<div class="b" style="left:0;width:300px;background:#F2B632"></div>
<div class="b" style="left:316px;width:430px;background:#0F5E5A"></div>
<div class="b" style="left:762px;width:318px;background:#D98A9F"></div>
<p><span>{phrase}</span></p>
<img src="data:image/png;base64,{ecran}">
"""


def bandes():
    lignes = [
        (28, [("#F2B632", 0, 190), ("#0F5E5A", 206, 520), ("#D98A9F", 742, 300)]),
        (438, [("#0F5E5A", 0, 330), ("#D98A9F", 346, 250), ("#F2B632", 612, 412)]),
    ]
    return "".join(
        f'<div class="b" style="top:{y}px;left:{x}px;width:{l}px;background:{c}"></div>'
        for y, morceaux in lignes
        for c, x, l in morceaux
    )


def police(nom):
    return base64.b64encode((POLICES / nom).read_bytes()).decode()


def photo(html, largeur, hauteur):
    with tempfile.TemporaryDirectory() as dossier:
        page, image = Path(dossier, "page.html"), Path(dossier, "image.png")
        page.write_text(f"<!doctype html><meta charset=utf-8><style>body{{margin:0}}</style>{html}")
        subprocess.run(
            [
                CHROMIUM,
                "--headless",
                "--no-sandbox",
                "--hide-scrollbars",
                "--force-device-scale-factor=1",
                "--default-background-color=00000000",
                f"--window-size={largeur},{hauteur}",
                f"--screenshot={image}",
                page.as_uri(),
            ],
            check=True,
            capture_output=True,
            timeout=30,
        )
        vue = Image.open(image)
        vue.load()
        assert vue.size == (largeur, hauteur), vue.size
        return vue.convert("RGBA")


def images():
    def icone(coins):
        return (
            f"<div style='width:1024px;height:1024px;border-radius:{coins};overflow:hidden'>"
            f"{dessin('18 18 72 72')}</div>"
        )

    def reduire(image, taille):
        return image.resize((taille, taille), Image.LANCZOS)

    # Google arrondit lui-même les coins.
    reduire(photo(icone("0"), 1024, 1024), 512).save(FICHE / "icone-512.png", optimize=True)

    # Android 7 ne connaît pas l'icône adaptative.
    ronde = photo(icone("22%"), 1024, 1024)
    for dossier, taille in [("m", 48), ("h", 72), ("xh", 96), ("xxh", 144), ("xxxh", 192)]:
        reduire(ronde, taille).save(RES / f"mipmap-{dossier}dpi/ic_launcher.png", optimize=True)

    # La pièce seule, sans les bandes.
    piece = re.sub(r'<g id="fond">.*?</g>', "", dessin("26 26 56 56"), flags=re.S)
    banniere = BANNIERE.format(
        gras=police("Roboto-Bold.ttf"),
        normal=police("Roboto-Regular.ttf"),
        bandes=bandes(),
        piece=piece,
    )
    photo(banniere, 1024, 500).convert("RGB").save(FICHE / "banniere.png", optimize=True)

    # Google refuse la transparence dans les captures.
    for capture in sorted((FICHE / "captures").glob("*.png")):
        Image.open(capture).convert("RGB").save(capture, optimize=True)

    avec_phrases = FICHE / "captures/avec-phrases"
    avec_phrases.mkdir(exist_ok=True)
    for nom, phrase in PHRASES.items():
        ecran = (FICHE / f"captures/{nom}.png").read_bytes()
        page = CAPTURE.format(
            gras=police("Roboto-Bold.ttf"),
            phrase=phrase,
            ecran=base64.b64encode(ecran).decode(),
        )
        image = photo(page, 1080, 1920).convert("RGB")
        image.save(avec_phrases / f"{nom}.png", optimize=True)


android()
images()
