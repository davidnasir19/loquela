# Loquela — Ta voix, libérée 🎙️

App iOS d'accompagnement de la fluence (bégaiement / zozotement) : scan
diagnostique au micro, coach IA d'exercices guidés, simulateur de position de
la langue, et suivi de progression — le tout dans une interface **Liquid
Glass** sombre et animée.

> ⚠️ Honnêteté d'abord : aucune app ne garantit « 100 % » la disparition d'un
> bégaiement — c'est médicalement faux. Loquela est conçue comme un
> accompagnement quotidien mesurable (techniques de fluence validées :
> easy onset, contact léger, rythme syllabique, respiration), et encourage
> explicitement le suivi par un orthophoniste.

## ✨ Ce que l'app fait aujourd'hui

| Module | Description |
|---|---|
| **Splash animé** | Logo « goutte de voix » : blob organique en harmoniques sinusoïdales, halo dégradé, onde sonore interne |
| **Onboarding** | 3 écrans, transitions liquides, objectif quotidien |
| **Accueil** | Anneau de sévérité animé, streak, temps du jour, points gagnés, raccourcis |
| **Scan diagnostique (4 étapes)** | 1) test du micro avec badge qualité (dBFS) · 2) phonation tenue chronométrée · 3) 10 mots ciblés par phonème · 4) parole spontanée 60 s → **score de sévérité 0-100**, taux de disfluencies/min, blocs détectés, débit, stabilité, phonèmes à travailler |
| **Coach** | 6 exercices par technique (easy onset, contact léger, rythme, R, S, phrases), ordonnancés selon les phonèmes faibles du dernier scan |
| **Session guidée** | Écoute → Parle → Feedback en temps réel (détection de fin de parole par silence de 1 s), score par répétition, résumé |
| **Simulateur de langue** | Coupe sagittale animée (apex / dorsum / racine / voile du palais) qui **morph** vers la position cible de chaque phonème (/r/ /s/ /l/ /t/ /k/ /ch/) |
| **Scan caméra langue (expérimental)** | Aperçu caméra frontale + contours de la bouche via Vision (`VNDetectFaceLandmarksRequest`), 100 % on-device |
| **Respiration** | Orbe en verre 4-4-6 (inspiration/pause/expiration), 3 cycles |
| **Progrès** | Swift Charts : courbe du score entre scans, barres d'activité 7 jours, séances récentes |
| **Réglages** | Prénom, objectif, sensibilité micro, scan caméra, effacement des données |

## 🎨 Design system Liquid Glass

Conforme aux API iOS 26 (références : [liquidglassdesign.com](https://liquidglassdesign.com/blog/swiftui-liquid-glass)) :

- `glassEffect(.regular / .clear)` derrière **tous** les contrôles et cartes,
  avec repli automatique en `Material` (`.regularMaterial` / `.ultraThinMaterial`)
  sous iOS 26 → l'app compile et tourne dès iOS 17 ;
- `.interactive()` sur les boutons pressables (`GlassPressable`) : flexion du
  verre au toucher + haptique (`UIImpactFeedbackGenerator`) ;
- `matchedGeometryEffect` sur la barre d'onglets : la pilule de sélection
  **glisse** d'un onglet à l'autre ;
- verre uniquement sur la couche de contrôles/navigation (HIG) — le contenu
  (textes, données, graphiques) reste net ;
- fond de scène `AmbientBackground` : 3 blobs de lumière animés (cyan /
  indigo / rose) qui donnent vie aux reflets du verre ;
- `contentTransition(.numericText())`, ressorts asymétriques, score ring avec
  dégradé angulaire lumineux.

## 🧠 Architecture

```
Loquela/
├── App/            LoquelaApp, Splash, Onboarding, RootView (tab bar verre)
├── DesignSystem/   Theme, Glass (compat iOS 26/17), GlassPressable,
│                   AmbientBackground, ScoreRing, Haptics
├── Domain/         Models (DiagnosticResult, Exercise, PhonemeTarget…),
│                   AppStore (persistance JSON locale)
├── Audio/          AudioCaptureEngine (AVAudioEngine + vDSP RMS/ZCR),
│                   FluencyEngine (onsets, bursts, blocs, stabilité)
└── Features/       Home, Diagnostic, Coach, Tongue, Breathing, Progress, Settings
```

Points clés :

- **`FluencyEngine`** est un moteur de fluence par enveloppe d'énergie :
  segments sonores (onset/offset), bursts courts rapprochés (répétitions),
  silences intra-mot (blocs), régularité de phonation. Le `protocol
  AudioCaptureEngineProtocol` + le moteur découplé permettent de brancher
  sans toucher aux vues : `SFSpeechRecognizer` (reconnaissance de mots
  réels), un modèle CreateML de classification des disfluencies, ou une
  analyse spectrale (MFCC) plus fine.
- **Toutes les données restent sur l'appareil** (JSON local, aucune image ni
  audio envoyé).

## 🚀 Lancer le projet (iOS ou macOS)

Le projet est **multiplateforme** : deux cibles partagent le même code.

1. Installer [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
2. `cd loquela-app && xcodegen` → génère `Loquela.xcodeproj`
3. Ouvrir dans Xcode (≥ 16)
4. Choisir la cible puis ▶︎ Run :
   - **Loquela** → simulateur iPhone (iOS 17+)
   - **LoquelaMac** → **app Mac native** (macOS 14+), fenêtre « téléphone » centrée, micro et caméra du Mac utilisés directement
5. Autoriser le micro (et la caméra pour le scan langue) quand demandé

Spécificités macOS : haptique désactivée (pas de moteur), permissions micro/caméra via
`AVCaptureDevice`, aperçu caméra en `NSViewRepresentable`, icône dédiée `AppIconMac`.

## 🖥️ Aperçu sans Xcode

`preview/index.html` — page autonome qui reproduit le design et les animations
(splash, accueil, scan, coach, simulateur de langue animé, progrès).
Double-clique dessus ou sers-la en local (`python3 -m http.server -d preview 8000`
puis http://localhost:8000 sur **ta propre machine**).

L'icône est déjà dans `Loquela/Resources/Assets.xcassets` (générée par
`scripts/generate_icon.py`, sans dépendance).

## 🗺️ Feuille de route proposée (idées v2)

1. **Reconnaissance de mots réels** — brancher `SFSpeechRecognizer` (fr-FR,
   on-device) sur `FluencyEngine` : détection mot par mot des répétitions
   (« m-m-maison »), substitutions, omissions, avec le mot exact attendu.
2. **Modèle CreateML personnel** — après 10 scans, entraîner un classifieur
   de disfluencies sur les MFCC de l'utilisateur (précision >> heuristiques).
3. **Langue 3D temps réel** — remplacer la coupe 2D par un modèle RealityKit
   (USDZ de coupe crânienne) + capture de la langue réelle via caméra frontale
   grand angle + `Vision` (contours) pour un mode « miroir augmenté ».
4. **Mode DAF (Delayed Auditory Feedback)** — l'effet choral : l'app rejoue
   la voix avec 50-200 ms de retard via écouteurs ; réduit les blocages chez
   beaucoup de personnes qui bégaient.
5. **Scénarios d'exposition progressive** — appeler un service vocal fictif,
   lire à voix haute contre un minuteur, puis « conversation » avec une voix
   de synthèse qui pose des questions (désensibilisation à l'anxiété de parole).
6. **Apple Watch** — sessions respiratoires au poignet + rappels discrets.
7. **Export orthophoniste** — PDF du rapport de scan (score, courbe,
   phonèmes) à partager avant une séance.
8. **Journal émotionnel** — note de confiance avant/après chaque prise de
   parole réelle, corrélée aux scores.

## ⚖️ Limites connues de la v1

- Le score de sévérité est **indicatif** (heuristiques d'énergie), pas un
  instrument clinique type SSI-4/TOCS.
- La détection « mot correct » arrive avec la v2 (SFSpeechRecognizer).
- Le scan caméra de langue est un miroir assisté (contour de bouche), pas
  encore un tracking de langue 3D.
