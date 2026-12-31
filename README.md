# Vue de Bébé — Simulateur de vision du nourrisson (iPhone)

Application iPhone qui utilise la caméra pour **simuler en direct ce que voit un bébé**, de la naissance à 3 ans (36 mois).
Un curseur d'âge fait évoluer la netteté et l'intensité des couleurs de l'image caméra jusqu'à 12 mois, puis les maintient constants
jusqu'à 36 mois, faute de source décrivant leur évolution au-delà de la première année.

> **Ce README est la référence des spécifications.** À chaque itération de développement : le relire en entier
> (surtout §3 à §6), coder en s'y conformant, puis le mettre à jour (§10 et §13) **avant** de conclure l'itération.

| | |
|---|---|
| **Statut** | Itérations 1 et 1.1 (0–36 mois) fusionnées avec les correctifs Xcode et le nettoyage Swift 6 — compilées et testées dans Xcode **avant** cette fusion ; **fusion non recompilée**, **non validée sur iPhone** (voir §12) |
| **Plateforme** | iPhone, iOS 16+, SwiftUI, portrait ; app en Swift 5, package `VueBbCore` en `swift-tools-version 6.0` (**Xcode 16+ requis**, tests en Swift Testing) |
| **Rendu** | AVFoundation → Core Image → Metal (GPU), 30 fps visés |
| **Langue de l'app** | Français |

---

## 1. Règles à suivre à chaque itération

1. **La source prime.** Tout comportement lié à l'âge doit pouvoir se rattacher à une phrase de la page de référence (§3).
   Ce que la page ne dit pas est listé en §5 : ne pas l'inventer.
2. **Étiqueter chaque valeur numérique** : **S** = issue de la source, **H** = hypothèse d'ingénierie (§6.3).
   Jamais de **H** présentée comme une donnée de la source, ni dans le code, ni dans l'app, ni ici.
3. **Modifier le README d'abord** si une valeur, une règle ou une exigence change ; puis le code ; puis les tests.
4. **Un seul endroit pour le modèle** : `Packages/VueBbCore` (Swift pur, testé). L'app n'y ajoute aucune constante liée à l'âge.
5. **Confidentialité** : aucune image n'est enregistrée ni envoyée hors de l'appareil sans exigence explicite ajoutée en §7 (NF3).
6. **Honnêteté du statut** : dans §10, ne passer une itération à « validée » qu'après exécution réelle (tests + checklist §12).
7. Ajouter une ligne au journal (§13) à chaque itération.

---

## 2. Objectif et périmètre

**But** : donner à un parent, un étudiant, un curieux, une intuition *visuelle* de la vision du nourrisson et de sa progression
sur les trois premières années (flou, couleurs ternes au début, puis netteté et couleurs qui s'installent). Les effets évoluent
jusqu'à 12 mois, puis restent constants jusqu'à 36 mois : cette seconde période est un prolongement d'interface, pas une donnée sourcée.

**Dans le périmètre** : simulation illustrative en temps réel via la caméra ; fiches d'information tirées de la source ; comparaison avec la vue adulte.

**Hors périmètre** : outil médical ou de dépistage ; mesure d'acuité ; conseils de santé au-delà du rappel de consulter ;
comptes, réseau, publicité, stockage des images.

---

## 3. Source de référence et synthèse fidèle

- **Page** : <https://opticalairlines.com/blogs/news/la-vision-des-nouveau-nes-un-voyage-fascinant-de-la-naissance-a-12-mois>
- **Titre** : « La vision des nouveau-nés : Un voyage fascinant de la naissance à 12 mois » — Optical Airlines
- **Lue le** : 2026-11-17 (texte complet récupéré et relu)
- **Nature** : article de blog d'un opticien en ligne (vulgarisation grand public, pas une publication médicale).
  Les chiffres ne sont pas sourcés dans l'article.

**Source 2 (ajoutée le 2026-12-31)** : <https://www.parclaservision.fr/comment-voit-bebe/> — Parc Laser Vision, article grand public,
lui aussi non sourcé scientifiquement. Elle apporte des repères sur les couleurs par âge, la distance de mise au point et le champ visuel (§3.3).
En cas de désaccord entre les deux sources, voir §3.2.

### 3.1 Ce que dit la page, par âge

| Âge | Ce que dit la page (citations courtes ou reformulation fidèle) |
|---|---|
| **Naissance** | « l'acuité visuelle à la naissance est très limitée, environ **1/30e** de celle d'un adulte » · « le bébé perçoit les contrastes, mais sa vision reste **floue** » · « capables de distinguer les contrastes et les mouvements » dès les premiers jours · « particulièrement attirés par les visages humains, notamment celui de leur mère » |
| **Couleurs à la naissance** | « les nouveau-nés ne naissent **pas avec une vision en noir et blanc** » · cônes et bâtonnets présents mais « pas encore pleinement fonctionnels » → « la palette chromatique du nourrisson est initialement **limitée** » |
| **1–2 mois** | « commence à distinguer les formes et les couleurs » · « Sa capacité à suivre des objets en mouvement s'améliore **considérablement** » · fixe intensément le visage de ses parents |
| **2–3 mois** | « commencent à distinguer les **couleurs primaires : le rouge, le bleu et le vert** » |
| **3 mois** | « commence à percevoir les couleurs et à suivre des objets en mouvement » · reconnaissance des visages plus précise : « différencier le visage de sa mère de celui d'un étranger » |
| **4 mois** | « la vision du nourrisson s'affine encore » · « suivre des objets en mouvement **rapide** » · « commence à coordonner sa vision avec ses mouvements de main » · couleurs primaires différenciées « de manière plus précise » |
| **6 mois** | « sa vision devient **plus nette** et sa perception de la **profondeur** s'améliore » · « la plupart des bébés sont capables de percevoir **toutes les couleurs de base** » |
| **10–12 mois** | « Sa capacité visuelle se rapproche désormais de celle d'un **adulte** » · identifie « avec précision les formes, les couleurs et les visages familiers » · mémoire visuelle : se souvient d'objets/personnes hors de son champ de vision (permanence de l'objet) |
| **Stimulation** | contrastes marqués, couleurs vives, motifs géométriques simples, suivre un objet en mouvement (coordination œil-main) ; plus tard livres d'images, puzzles, cache-cache |
| **Suivi médical** | examen ophtalmologique précoce (amblyopie, strabisme) ; consulter en cas de doute |

**Mois non décrits par la source 1 : 5, 7, 8, 9** (le 5 est couvert par la source 2, §3.3). Les autres sont obtenus par interpolation (§6).

### 3.2 Ambiguïtés de la source et arbitrages retenus

| # | Ambiguïté | Arbitrage |
|---|---|---|
| A1 | Couleurs : « formes et couleurs » dès 1–2 mois, « couleurs primaires » à partir de 2–3 mois, « commence à percevoir les couleurs » à 3 mois. | Saturation **non nulle dès la naissance**, croissante dès 1 mois, plus marquée entre 2 et 4 mois, complète vers 6 mois. |
| A2 | Source 1 : « pas de noir et blanc » et « palette limitée » ; source 2 : « nuances de gris » à la naissance. | Saturation de départ **très basse mais > 0** (0,10, H4) : quasi gris, jamais de gris pur. |
| A3 | « Se rapproche de celle d'un adulte » à 10–12 mois (pas « égale »). | Acuité = 1,0 à 12 mois par simplification (H2). |
| A4 | Source commerciale non sourcée scientifiquement. | L'app se présente comme **illustrative** (écran « À propos »), jamais comme exacte médicalement. Toute précision médicale supplémentaire doit être recoupée avec des sources ophtalmologiques avant d'entrer dans ce README. |
| A5 | Source 2 : le rouge et le vert apparaissent à **1 mois (de près)**, le bleu/vert précis à 3 mois, le jaune à 4 mois, beige/rose à 5 mois ; la source 1 parle de « primaires » (rouge, bleu, vert) dès 2–3 mois. | Les deux sont compatibles : saturation globale croissante, avec des jalons à 1, 3, 4 et 5 mois (H4). Le détail par teinte est renvoyé à I2. |
| A6 | La demande couvre 0–3 ans, mais la source s'arrête à 12 mois. | Le curseur est étendu à 36 mois. Après 12 mois, les paramètres restent ceux de 12 mois (**H8**) et l'app affiche cette limite. |

### 3.3 Ce que dit la source 2 (Parc Laser Vision), par âge

| Âge | Ce que dit la page |
|---|---|
| **Naissance** | vision « très floue », perception en **nuances de gris** · besoin d'environ **50 fois plus de lumière** qu'un adulte · se tourne vers les sources lumineuses |
| **2–3 jours** | perçoit visages et expressions à environ **20 cm** ; **au-delà de 60 cm, tout devient flou** |
| **1 mois** | commence à percevoir le **rouge et le vert**, mais seulement **de près** ; détails indistincts |
| **2 mois** | voit à **60 cm**, avec un angle de **30°** |
| **3 mois** | perception lumineuse meilleure ; distingue précisément les couleurs proches (**bleu et vert**) et les détails des objets proches |
| **4 mois** | commence à percevoir le **jaune** ; champ de vision plus large quand il relève la tête |
| **5 mois** | voit sur les côtés ; vision **binoculaire** → **relief** ; couleurs intermédiaires (**beige, rose**) |
| **6 mois** | champ de vision de **60°** ; évalue de mieux en mieux les distances |
| **1 an** | vision proche de l'adulte : nette, toutes les couleurs et nuances, relief précis |

Non traités par cette page : contraste, suivi du regard.

### 3.4 Extension de 12 à 36 mois

Aucune source décrivant l'évolution de la vision entre 12 et 36 mois n'a été ajoutée. L'extension ne doit donc pas être présentée
comme une simulation médicale de cette période : l'acuité et la saturation sont maintenues à leurs valeurs de 12 mois (**H8**).
Seuls l'âge affiché et la fiche explicite « Après 12 mois » changent sur cette partie du curseur.

---

## 4. Ce que la source ne dit pas — non simulé

Tant qu'une source validée n'est pas ajoutée ici, **ne pas simuler** :

- **N1** distance de mise au point : la source 2 donne des repères (≈ 20 cm à la naissance, flou au-delà de 60 cm ; voir §3.3) mais l'app ne connaît pas la distance des objets → **non simulé** avant I5 (profondeur) ;
- **N2** champ visuel : la source 2 donne 30° à 2 mois et 60° à 6 mois (§3.3) → **non simulé** pour l'instant (piste : rétrécissement/vignettage du champ, à planifier) ;
- **N3** sensibilité à la lumière, éblouissement, adaptation (la source 2 dit seulement « ≈ 50 fois plus de lumière » à la naissance) ;
- **N4** valeurs d'acuité intermédiaires (autres que 1/30e à la naissance et « proche adulte » à 10–12 mois) ;
- **N5** perception de contraste chiffrée (la page dit seulement que les contrastes sont perçus) ;
- **N6** vision binoculaire, convergence, strabisme physiologique ;
- **N7** évolution de l'acuité et des couleurs entre 12 et 36 mois : aucun changement supplémentaire n'est simulé (**H8**).

---

## 5. Cartographie source → simulation

| Énoncé de la source | Effet simulé | Itération |
|---|---|---|
| Acuité 1/30e à la naissance, vision floue, plus nette à 6 mois, proche adulte à 10–12 mois | **Flou gaussien** décroissant avec l'âge | I1 ✅ |
| Palette limitée à la naissance, primaires dès 2–3 mois, toutes les couleurs de base à 6 mois | **Saturation globale** croissante | I1 ✅ |
| Primaires (rouge, bleu, vert) perçues avant les autres couleurs ; rouge/vert dès 1 mois, jaune à 4 mois, beige/rose à 5 mois (source 2) | **Saturation sélective par teinte** | I2 |
| Suivi des objets qui s'améliore (1–2 mois), objets rapides (4 mois) | **Persistance temporelle / traînée** sur les mouvements rapides | I3 |
| Attirance pour les visages, reconnaissance plus précise à 3 mois | **Mise en avant des visages** (Vision framework) | I4 |
| Perception de la profondeur qui s'améliore vers 6 mois ; relief dès 5 mois ; flou au-delà de 60 cm (source 2) | **Indices de profondeur** (LiDAR/profondeur) atténués avant 6 mois | I5 |
| Champ visuel 30° à 2 mois, 60° à 6 mois (source 2) | **Rétrécissement du champ** (non implémenté) | à planifier |
| Mémoire visuelle / permanence de l'objet (10–12 mois) | Pas d'effet visuel : **information textuelle** uniquement | I1 ✅ |
| Absence de source après 12 mois | Acuité et saturation constantes de 12 à 36 mois, avec limite affichée | I1.1 ✅ (**H8**) |

---

## 6. Modèle de simulation

### 6.1 Pipeline

```
Caméra (1280×720, portrait 720×1280) ─► CIImage ─► [Acuité : flou gaussien] ─► [Couleurs : saturation] ─► Metal (plein écran, remplissage centré)
                                                       σ en pixels                CIColorControls
```

`BabyVisionModel` (VueBbCore) calcule les paramètres à partir de l'âge ; `BabyVisionRenderer` (app) les applique ;
`MetalPreviewView` dessine. Les itérations suivantes ajoutent des étapes dans `BabyVisionRenderer`.

### 6.2 Formules (code : `Packages/VueBbCore/Sources/VueBbCore/BabyVisionModel.swift`)

- **Acuité décimale** (1,0 = adulte 20/20), interpolation géométrique entre les deux repères :
  `A(m) = (1/30) · 30^(m/12) = 30^(m/12 − 1)`, m borné à [0 ; 12]. *(1/30 : S — interpolation et 1,0 à 12 mois : H1, H2)*
- **Équivalent Snellen** : `20 / A` (1/30 ⇒ 20/600).
- **Fréquence limite** : `f_c = 30 · A` cycles par degré.
- **Flou équivalent** (σ gaussien, en degrés) : `σ° = k / f_c`, `k = √(ln 10 / 2π²) ≈ 0,3415`.
  Un flou de ce σ ramène à 10 % le contraste d'un réseau de fréquence `f_c`. *(H3)*
- **Conversion en pixels** : `σ_px = max(σ° − σ°_adulte, 0) × (largeur_image_px / champ_côté_court°) × intensité`, avec `σ°_adulte = k / 30` (flou déjà présent dans l'image de la caméra).
  Le champ du côté court se déduit du champ horizontal fourni par la caméra :
  `2·atan(tan(h/2) × court/long)` (≈ 38° pour un iPhone grand-angle en 16:9).
- **Saturation** : interpolation linéaire entre les points de contrôle ci-dessous. *(H4)*
- **Extension 12–36 mois** : l'âge sélectionné est borné à [0 ; 36], mais les calculs d'acuité et de saturation sont bornés à [0 ; 12].
  Pour tout âge supérieur à 12 mois, `A(m) = A(12)` et `saturation(m) = saturation(12)`. *(H8)*

### 6.3 Valeurs de référence (image 720 px de large, champ 38°)

| Âge (mois) | Acuité | Snellen | σ° | σ px ×1 | σ px ×3 (défaut) | Saturation |
|---:|---:|:---:|---:|---:|---:|---:|
| 0 | 0,033 (1/30) **S** | 20/600 | 0,342 | 6,3 | 18,8 | 0,10 |
| 1 | 0,044 | 20/452 | 0,257 | 4,7 | 14,0 | 0,20 |
| 2 | 0,059 | 20/340 | 0,194 | 3,5 | 10,4 | 0,30 |
| 3 | 0,078 | 20/256 | 0,146 | 2,6 | 7,7 | 0,55 |
| 4 | 0,104 | 20/193 | 0,110 | 1,9 | 5,6 | 0,70 |
| 6 | 0,183 | 20/110 | 0,062 | 1,0 | 2,9 | 0,92 |
| 9 | 0,427 | 20/47 | 0,027 | 0,3 | 0,9 | 0,96 |
| 12 | 1,000 | 20/20 | 0,011 | **0** | **0** | 1,00 |
| 24 | 1,000 **H8** | 20/20 | 0,011 | **0** | **0** | 1,00 **H8** |
| 36 | 1,000 **H8** | 20/20 | 0,011 | **0** | **0** | 1,00 **H8** |

Les colonnes σ px sont celles du flou *appliqué* : on retranche le flou d'un adulte à 20/20 (σ° = 0,011), déjà présent dans l'image de la caméra,
donc le flou est nul à 12 mois (corrigé le 2026-12-31 : l'image restait légèrement floue à 12 mois).

Ces valeurs sont reproductibles avec `tools/prototype/baby_vision_proto.py` et couvertes par les tests de `VueBbCore`.

### 6.4 Hypothèses d'ingénierie (H) — à valider et à réviser

| # | Hypothèse | Pourquoi | Comment la remettre en cause |
|---|---|---|---|
| **H1** | Acuité interpolée **géométriquement** entre 0 et 12 mois | La source ne donne que deux repères ; la progression est plus rapide au début | Remplacer par des points de contrôle sourcés (lève N4) |
| **H2** | Acuité = **1,0 à 12 mois** | Simplification de « se rapproche de l'adulte » | Idem |
| **H3** | Flou gaussien dont le σ ramène le contraste à 10 % à la fréquence limite ; l'angle de champ est celui de la caméra | Lien physique simple entre acuité et flou, sans constante arbitraire | Comparer au rendu sur appareil ; ajuster `k` |
| **H4** | Points de contrôle de saturation : 0 → 0,10 · 1 → 0,20 · 2 → 0,30 · 3 → 0,55 · 4 → 0,70 · 5 → 0,85 · 6 → 0,92 · 12 → 1,00 | Respecte A1/A2/A5 et les jalons des deux sources : nuances de gris à la naissance, rouge/vert à 1 mois, bleu/vert à 3, jaune à 4, beige/rose à 5, toutes les couleurs à 6 | Idem ; I2 raffine par teinte |
| **H5** | **Intensité ×3 par défaut** (plage ×1 à ×5) | ×1 est exact pour l'angle de champ de la caméra, mais l'écran, regardé à bout de bras, n'occupe que ≈ 11° (7 cm à 35 cm) contre ≈ 38° pour la scène : l'effet paraît donc ≈ 3 à 4× plus discret qu'il ne le serait pour le bébé | Régler après tests sur appareil |
| **H6** | **Pas de baisse de contraste globale** | La source dit que les contrastes sont perçus ; le flou réduit déjà les détails fins | Ne l'ajouter que si une source le justifie (N5) |
| **H7** | Paramètres des défauts visuels (§6.5) | Illustration pédagogique, aucune source ni mesure | À valider visuellement ; ne jamais présenter comme médical |
| **H8** | **Acuité et saturation constantes après 12 mois**, jusqu'à 36 mois | Étendre le curseur à 3 ans sans inventer une progression absente de la source | Ajouter une source validée pour 12–36 mois, puis remplacer le plateau par des points de contrôle sourcés |

Planches de référence du prototype (scène synthétique ; naissance → 12 mois) :

- Intensité ×1 : `docs/reference/proto_intensity_x1.png`
- Intensité ×3 (défaut) : `docs/reference/proto_intensity_x3.png`

![Référence ×3](docs/reference/proto_intensity_x3.png)

### 6.5 Défauts visuels (menu) — hypothèse **H7**

Les défauts visuels ne viennent **pas** des sources de §3 : ce sont des effets **illustratifs**, sans valeur médicale (code : `VisionCondition.swift`
pour les paramètres, `ConditionRenderer.swift` pour les filtres). La sévérité va de 0 (aucun effet) à 1.

| Défaut | Rendu | Limite |
|---|---|---|
| Myopie, hypermétropie, presbytie | Flou gaussien uniforme (σ = 1,2 % / 0,6 % / 0,8 % du côté court × sévérité) | L'app ne connaît pas la distance des objets : pas de netteté « de près » ou « de loin » |
| Astigmatisme | Flou directionnel à 45° | Axe fixe |
| Daltonisme (3 types) | Matrices de dichromatie de Machado et al. (2009), interpolées avec l'identité selon la sévérité | Appliquées sur les valeurs de l'image (sans linéarisation) |
| Cataracte | Léger flou + contraste réduit + jaunissement + voile clair | — |
| DMLA | Tache centrale floue et sombre | — |
| Glaucome | Vision « en tunnel » (champ conservé 80 % → 20 % du côté court) | — |

Ces valeurs sont des choix d'ingénierie à ajuster visuellement sur appareil. Le mode « défaut visuel » remplace la vue de bébé (pas de cumul avec l'âge).

---

## 7. Exigences

### 7.1 Fonctionnelles

| ID | Exigence | Source / statut |
|---|---|---|
| F1 | Flux caméra temps réel plein écran, portrait ; caméra arrière par défaut, bascule vers la frontale (miroir) | — |
| F2 | Curseur d'âge 0–36 mois par pas de 0,5 mois + raccourcis 0, 1, 2, 3, 4, 6, 9, 12, 24, 36 | — |
| F3 | Effet d'acuité : flou selon §6.2, constant après 12 mois | S + H1–H3 + H8 |
| F4 | Effet de couleurs : saturation selon §6.2, constante après 12 mois | S + H4 + H8 |
| F5 | Fiche d'étape reprenant **uniquement** le texte des sources (`AgeStages`) jusqu'à 12 mois, avec mention explicite des mois sans description ; fiche « Après 12 mois » indiquant le plateau H8 au-delà | S + H8 |
| F6 | Comparaison : maintenir le bouton œil pour voir l'image d'origine | — |
| F7 | ~~Réglage de l'intensité du flou~~ **retiré** : intensité fixe ×3 (`BabyVisionModel.defaultIntensity`) | H5 |
| F12 | Menu « type de vision » (icône lunettes) : vue de bébé ou défaut visuel — myopie, hypermétropie, presbytie, astigmatisme, daltonisme (protanopie, deutéranopie, tritanopie), cataracte, DMLA, glaucome — avec curseur de sévérité (§6.5) | H7 |
| F11 | Mise au point **automatique continue**, centrée par défaut ; un appui sur l'image déplace le point de référence ; bouton « scope » = retour au centre | — |
| F8 | Indicateurs affichés : netteté (% de l'adulte + équivalent Snellen) et intensité des couleurs (%) | — |
| F9 | Repli sans caméra (simulateur, autorisation refusée) : image de démonstration + bandeau ; bouton « Réglages » si refus | — |
| F10 | Écran « À propos » : méthode, source (lien), limites (non médical), confidentialité | A4 |

### 7.2 Non fonctionnelles

| ID | Exigence |
|---|---|
| NF1 | iOS 16+, iPhone, portrait, Swift 5 (mode de langage), SwiftUI |
| NF2 | Cible : 30 fps stables sur iPhone 12 ou plus récent, sans échauffement notable en 5 min (**à mesurer**) |
| NF3 | Traitement 100 % local ; aucune image enregistrée ni envoyée ; aucun accès réseau (hors ouverture du lien source par l'utilisateur) |
| NF4 | Interface en français (anglais prévu en I7) |
| NF5 | Libellés VoiceOver sur les contrôles ; Dynamic Type à vérifier (I7) |
| NF6 | Modèle isolé dans `VueBbCore`, testable sans simulateur (`swift test`) |

---

## 8. Architecture

```
VueBb/
├── README.md                      ← ce document (spécifications)
├── project.yml                    ← définition du projet Xcode (XcodeGen)
├── Packages/VueBbCore/            ← modèle de vision : Swift pur + tests (swift test)
│   ├── Sources/VueBbCore/BabyVisionModel.swift   (acuité, saturation, flou, géométrie, libellés)
│   ├── Sources/VueBbCore/AgeStage.swift          (fiches d'étape et limite après 12 mois)
│   └── Tests/VueBbCoreTests/
├── VueBb/                         ← app iOS
│   ├── VueBbApp.swift · ContentView.swift
│   ├── Camera/    CameraController.swift (AVFoundation) · FrameStore.swift
│   ├── Rendering/ BabyVisionRenderer.swift (filtres Core Image) · MetalPreviewView.swift (MTKView) · DemoScene.swift
│   └── Views/     ControlPanel.swift · InfoSheet.swift
├── tools/prototype/baby_vision_proto.py   ← prototype Python des mêmes formules (calibrage visuel)
├── .github/workflows/ios-build.yml        ← tests VueBbCore et compilation iOS sur macOS
└── docs/
    └── reference/                 ← planches de référence du rendu
```

---

## 9. Compiler et lancer

Prérequis : un Mac avec **Xcode 16 ou plus récent** (le package utilise `swift-tools-version 6.0` et Swift Testing).

```bash
brew install xcodegen
```

```bash
xcodegen generate
```

```bash
open VueBb.xcodeproj
```

Dans Xcode : cible **VueBb** → *Signing & Capabilities* → choisir votre *Team*, puis lancer sur un **iPhone réel**
(le simulateur n'a pas de caméra : il affiche l'image de démonstration).

Tests du modèle (sans simulateur) :

```bash
cd Packages/VueBbCore && swift test
```

Prototype Python (nécessite Pillow) :

```bash
python3 tools/prototype/baby_vision_proto.py 3 38 docs/reference
```

*Sans XcodeGen* : créer dans Xcode un projet iOS « App » (SwiftUI) nommé VueBb, supprimer ses fichiers par défaut, glisser le dossier `VueBb/`,
ajouter le package local `Packages/VueBbCore` (*File ▸ Add Package Dependencies ▸ Add Local*), et ajouter la clé
`NSCameraUsageDescription` dans l'Info.plist (texte dans `project.yml`).

---

## 10. Feuille de route et état des itérations

| Itération | Contenu | Critères d'acceptation | Statut |
|---|---|---|---|
| **I0** | Spécifications (ce README) | Source lue, tableau §3, hypothèses §6.4 | ✅ fait |
| **I1 — MVP** | Caméra live + curseur 0–12 mois + flou d'acuité + saturation + fiches d'étape + comparaison + intensité + repli sans caméra + « À propos » | F1–F10 ; tests `VueBbCore` verts ; checklist §12 passée sur iPhone réel | 🟡 **compilé et testé dans Xcode avant fusion ; non validé sur iPhone** |
| **I1.1 — 0–3 ans** | Curseur étendu à 36 mois, raccourcis 24/36 mois, libellés en années, plateau et fiche explicite après 12 mois | F2–F5 ; tests des bornes 24/36 et du plateau H8 ; checklist §12 passée sur iPhone réel | 🟡 **compilé et testé dans Xcode avant fusion ; non validé sur iPhone** |
| **I2** | **Couleurs sélectives** : rouge/bleu/vert gardent plus de saturation que jaune/orange/violet/rose entre 2 et 6 mois | À 3 mois, le rouge du jouet est visiblement plus saturé que le rose/orange ; à 6 mois, plus d'écart ; tests de la courbe par teinte | ⬜ |
| **I3** | **Mouvement** : persistance temporelle (traînée) sur les mouvements rapides avant 4 mois ; réduite progressivement | Un objet agité rapidement laisse une traînée à 1 mois, pas à 4 mois ; coût GPU mesuré ; **H** étiquetée | ⬜ |
| **I4** | **Visages** : détection (Vision) ; mise en avant des visages 0–3 mois ; indicateur « reconnaissance » à 3 mois | Visage détecté à ≥ 25 fps ; effet réglable ; **H** étiquetée (la source parle d'attention, pas de netteté) | ⬜ |
| **I5** | **Profondeur** : indices de profondeur atténués avant 6 mois (LiDAR / double caméra si dispo) | Repli propre si pas de capteur de profondeur ; **H** étiquetée | ⬜ |
| **I6** | **Capture / partage** de la vue simulée (photo, côte-à-côte avec l'original) | Clé `NSPhotoLibraryAddUsageDescription` ; aucune sauvegarde sans action explicite (NF3) | ⬜ |
| **I7** | **Qualité** : anglais, VoiceOver/Dynamic Type, paysage, mémorisation des réglages, icône, profilage Metal, tests UI | NF2, NF4, NF5 validées | ⬜ |

Légende : ✅ fait · 🟡 écrit mais non validé · ⬜ à faire.

---

## 11. Plan de test

- **Automatique** (`swift test`, dans `VueBbCore`) : acuité 1/30 à la naissance et 1,0 à 12 mois ; monotonie jusqu'à 12 mois ;
  bornes 0/36 mois et plateau H8 de 12 à 36 mois ; saturation > 0 à la naissance ; conversion degrés → pixels et plage d'intensité ;
  champ de vision ; libellés en mois et en années ; fiches d'étape, y compris « Après 12 mois ».
- **Manuel sur appareil** : checklist §12.
- **Visuel** : comparer le rendu sur une scène réelle aux planches `docs/reference/` (mêmes âges, ×1 et ×3).

## 12. Points à vérifier sur appareil (I1 / I1.1 — rien n'a été validé sur iPhone à ce jour)

Les itérations 1 et 1.1 ont été compilées dans Xcode (tests verts) **avant** la fusion des PR #2 et #3 ; la version fusionnée, elle, n'a pas encore été recompilée. À faire avant de passer I1 et I1.1 à ✅ :

- [ ] Après fusion : le projet se génère, **compile** avec Xcode 16+, et `swift test` passe (Swift 6 / Swift Testing).
- [ ] **Curseur 0–36 mois** : raccourcis 24/36, libellés « 1 an », « 2 ans », « 3 ans » et passage fluide par demi-mois.
- [ ] **Après 12 mois** : netteté et couleurs constantes, fiche « Après 12 mois » et limite H8 visibles.
- [ ] **Orientation** : l'image est à l'endroit et non inversée (caméra arrière). Aucun retournement manuel dans `MetalPreviewView.swift` :
      `CIContext.render(_:to:)` gère la différence d'origine verticale entre Core Image et Metal.
- [ ] Caméra frontale : effet miroir naturel, bascule sans blocage.
- [ ] **Flou** : `CIGaussianBlur.radius` est supposé égal au σ gaussien ; vérifier que le rendu correspond aux planches de référence (sinon ajuster, et noter l'écart en H3).
- [ ] Fluidité ≈ 30 fps, pas de surchauffe en 5 minutes (NF2).
- [ ] Autorisation : première demande, refus puis « Réglages », ré-autorisation.
- [ ] Mise en arrière-plan puis retour : le flux reprend.
- [ ] Maintien du bouton œil : bascule fluide original/bébé.
- [ ] Simulateur : image de démonstration + bandeau « Caméra indisponible ».

---

## 13. Journal des itérations

| Date | Itération | Notes |
|---|---|---|
| 2026-11-17 | I0 | Lecture de la source, rédaction du README (arbitrages A1–A4, non-simulé N1–N6, hypothèses H1–H6). |
| 2026-11-17 | I1 | Écriture du MVP (modèle + app). Valeurs du modèle recoupées avec le prototype Python ; **Swift non compilé** (pas de toolchain Apple dans l'environnement). |
| 2026-12-27 | I1.1 | Extension du curseur de 12 à 36 mois. Ajout de H8 : acuité et saturation constantes après 12 mois faute de source, fiche et écran « À propos » mis à jour. Workflow macOS activé ; **Swift non compilé localement**. |
| 2026-12-31 | I1 (correctifs) | Image à l'endroit (`flipVertically = false`) ; curseur d'intensité retiré (×3 fixe) ; mise au point manuelle (F11) ; flou nul à 12 mois (flou adulte retranché) ; **source 2** intégrée (§3.3, A2/A5, N1/N2, H4 : saturation 0,10 à la naissance, jalons 1/3/4/5 mois ; fiches d'étape enrichies). Compilé dans Xcode ; `swift test` vert ; **non validé sur iPhone**. |
| 2026-12-31 | I1 (ajout) | Mise au point automatique continue (centre par défaut, point tapé) ; menu des défauts visuels (F12, §6.5, H7) avec tests `VisionConditionTests`. **Non validé sur iPhone.** |
| 2026-12-31 | Fusion PR #2 + #3 | Réconciliation du nettoyage Swift 6 / Swift Testing (PR #3, incluant les correctifs Xcode) et de l'extension 0–36 mois (PR #2). Conflits résolus dans `BabyVisionModel`, ses tests (portés en Swift Testing), `InfoSheet` et ce README. **Collisions de numérotation corrigées** : le plateau 12–36 mois devient **H8** (H7 reste « défauts visuels »), l'ambiguïté « 0–3 ans » devient **A6** (A5 reste « source 2 »), l'extension devient **§3.4**. Fiche App Store alignée sur 0–36 mois. Prérequis relevé à Xcode 16+. **Syntaxe vérifiée, mais fusion non compilée ni testée** (aucune toolchain Apple dans l'environnement de fusion). |

---

## 14. Avertissement

VueBb est une **simulation illustrative**. Elle ne reflète pas fidèlement l'expérience visuelle d'un bébé, ne constitue pas un outil médical
et ne remplace pas un examen ophtalmologique. En cas de doute sur la vue d'un enfant, consulter un professionnel de santé.
