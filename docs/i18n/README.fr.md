<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <a href="README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <a href="README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="README.ko.md">한국어</a><br/>
  <a href="README.es.md">Español</a> &nbsp;·&nbsp; <strong>Français</strong> &nbsp;·&nbsp; <a href="README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  Consultez vos quotas de programmation assistée par IA et leur prochaine réinitialisation depuis la barre des menus de macOS ou la zone de notification de Windows.
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">Télécharger les guides hors ligne et toutes les captures · ZIP</a></p>
<!-- /offline-link -->

## Téléchargement et installation

| Système | Téléchargement | Installation |
| --- | --- | --- |
| Windows 10 / 11, préversion portable | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | Choisissez x64 pour la plupart des PC Intel ou AMD et ARM64 pour un PC Arm. Extrayez le ZIP dans un dossier permanent et lancez `agentBar.exe`. |
| macOS 14 ou version ultérieure sur Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | Ouvrez le DMG ou décompressez le ZIP, puis glissez `agentBar.app` dans Applications. |

Vérifiez le fichier avec [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt). La version Windows est distribuée sans signature. La version Mac porte une signature locale et n’a pas été notariée par Apple. Quittez l’ancienne version avant toute mise à jour.

## Passer au français

Au premier démarrage, l’interface est en chinois simplifié. Votre choix est ensuite mémorisé. Les liens en haut de cette page changent uniquement la langue de la documentation.

- **Windows** — Cliquez sur l’icône de notification puis sur le globe en bas à gauche et choisissez **Français**. [Voir le sélecteur de langue](../../assets/windows/languages-fr.png)
- **macOS** — Cliquez sur l’icône de la barre des menus, puis sur la roue dentée et choisissez 平台管理 → 界面语言 → Français.

## Panneau Windows

Un clic gauche ou droit sur l’icône affiche le pourcentage restant et le délai avant réinitialisation. À 10 % ou moins, la valeur passe au rouge. Cliquez sur un service pour voir l’heure locale précise et les quotas des autres modèles. Le panneau suit le thème de Windows. Si la zone de notification est indisponible, une fenêtre indépendante s’ouvre.

La vue par défaut **Deux colonnes** affiche côte à côte les quotas à court terme et les quotas hebdomadaires. Pour gagner de la place, cliquez sur la roue dentée en haut à droite et choisissez **Réglages → Disposition du panneau → Liste compacte**. La vue d’ensemble réapparaît aussitôt et le choix est conservé au redémarrage. Vous pouvez aussi appuyer sur `F10` et choisir **Disposition du panneau** dans le menu Windows.

<p align="center">
  <a href="../../assets/windows/tray-fr.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-fr.png" width="46%" alt="Deux colonnes en mode clair" /></a>
  <a href="../../assets/windows/compact-dark-fr.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-fr.png" width="46%" alt="Liste compacte en mode sombre" /></a>
</p>

[Réglages de disposition](../../assets/windows/settings-fr.png) · [Deux colonnes en mode sombre](../../assets/windows/tray-dark-fr.png) · [Liste compacte en mode clair](../../assets/windows/compact-fr.png)

Captures de l’application Windows avec des données d’exemple. [Détail par modèle](../../assets/windows/detail-fr.png)

L’actualisation a lieu toutes les trois minutes. Cliquez sur le bouton d’actualisation à gauche de la roue dentée ou appuyez sur `F5` pour la lancer immédiatement. Si la session expire, reconnectez-vous dans le terminal, puis actualisez manuellement. Appuyez sur `Échap` pour revenir en arrière.

| Service | Première utilisation |
| --- | --- |
| Codex | Installez la CLI Codex avec prise en charge de `app-server` et connectez-vous dans le terminal avec votre compte abonné. |
| Claude Code | La version 2.1.80 ou ultérieure est recommandée. Cliquez sur Claude Code et sélectionnez **Connecter les quotas Claude Code**. Redémarrez Claude Code, puis échangez un message avec un abonnement compatible pour que `statusLine` transmette les quotas. |
| Antigravity | Installez agy 1.5.28 ou ultérieur avec `agy login --status` et exécutez `agy login`. Gemini et les groupes de modèles supplémentaires sont affichés séparément. |

Les outils doivent figurer dans le `PATH`. Si une commande de barre d’état existe déjà, la configuration s’arrête et la conserve. Une fois Claude connecté, laissez l’EXE à sa place et déconnectez l’intégration avant de le supprimer. La préversion Windows prend en charge ces trois services.

## Barre des menus de macOS

<p align="center">
  <a href="../../assets/macos/layouts-fr.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-fr.png" width="762" alt="Deux colonnes et liste compacte avec des données de démonstration" /></a>
</p>

[Réglages de disposition](../../assets/macos/settings-fr.png) · [Cartes en mode sombre](../../assets/macos/dual-dark-fr.png) · [Liste en mode clair](../../assets/macos/compact-fr.png)

Par défaut, **Deux colonnes** affiche côte à côte les quotas à court terme et les quotas hebdomadaires. Pour voir plus de services, cliquez sur la roue dentée puis sur **Services → Général → Disposition du panneau → Liste compacte**. Le réglage prend effet immédiatement et reste actif après redémarrage. Les captures utilisent des données de démonstration.

Une seule icône dans la barre des menus, sans icône dans le Dock. Codex, Claude Code et Antigravity sont activés par défaut. Utilisez le sélecteur en haut pour afficher la part utilisée ou restante. La barre passe au rouge à 20 % restants ou moins. Le menu agentBar en haut à gauche permet de quitter l’application.

- Cliquez sur le nom du service pour vérifier la source, l’heure de collecte et la dernière vérification, ou actualiser ce service seul. En cas d’échec, l’ancienne mesure grise reste visible jusqu’à son expiration.
- Si le solde d’un quota supplémentaire valide tombe à 20 % ou moins, le panneau indique celui dont le pourcentage restant est le plus faible. Cliquez dessus pour consulter le détail. Aucune notification système supplémentaire n’est envoyée.
- Dans les réglages, réorganisez les services, masquez ceux qui ne sont pas détectés et choisissez le thème clair, sombre ou système. Pour un lancement automatique, ajoutez l’app aux éléments d’ouverture de macOS.
- Les alertes sont désactivées par défaut. Une fois activées, elles sont limitées à une par période dont la date de réinitialisation est connue. Les soldes monétaires et les données anciennes ou non vérifiées sont exclus.

### Antigravity et services supplémentaires

<p align="center">
  <a href="../../assets/macos/antigravity-fr.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-fr.png" alt="Exemple sur Mac avec quotas Antigravity, modèles et aide à la reconnexion" /></a>
</p>

Utilisez `brew install --cask antigravity-cli` pour installer l’outil ou `brew upgrade --cask antigravity-cli` pour le mettre à jour. Sur Mac, l’app utilise `agy usage --json` à partir d’agy 1.5.22. La fiche privilégie Gemini. Les autres groupes sont disponibles dans le détail. En cas d’erreur réseau, une nouvelle tentative est automatique. En cas de pause, copiez la commande de connexion, exécutez-la dans le terminal puis réessayez depuis la fiche. L’actualisation globale ignore les services en pause. Une clé API Gemini seule ne fournit pas les quotas d’abonnement.

| Service | Configuration sur Mac |
| --- | --- |
| Codex | Connectez-vous sur votre Mac. La priorité va au compte. Les journaux locaux peuvent servir hors ligne. |
| Claude Code | Activez le service dans les réglages. La configuration `statusLine` est sauvegardée et la commande précédente reste exécutée. agentBar n’envoie aucun message à votre place. |
| DeepSeek | Saisissez la clé API, vérifiez le solde, enregistrez puis activez le service. |
| Cursor / OpenCode | Indiquez la clé d’administration et le budget de référence, ou une commande qui renvoie les quotas au format JSON. |
| SiliconFlow, Kimi, OpenRouter et autres | Importez un modèle, une API HTTP ou une commande. Testez la configuration avant de l’enregistrer. |

### Consommation locale de jetons

La vue d’utilisation regroupe les sessions et archives Codex et les journaux des projets Claude Code. Les sept derniers jours sont affichés par défaut. Vous pouvez choisir la journée en cours ou les 30 derniers jours. Cliquez sur une barre pour isoler une journée, puis à nouveau pour revenir à la période entière. Développez un service pour voir les modèles. Les jetons en cache sont inclus une seule fois dans les entrées. Les comptes locaux peuvent être regroupés et l’activité d’autres appareils peut manquer, d’où des écarts possibles avec la facture. La désactivation efface l’index en mémoire et laisse les contrôles de quotas actifs.

[Utilisation](../../assets/usage-light.png)

## Diagnostic et compilation

Ces commandes interrogent les services activés. Retirez les informations privées avant de partager les résultats.

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

**macOS** nécessite les outils de ligne de commande Apple avec Swift 6.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

**Windows** nécessite Go 1.23 ou une version ultérieure. Exécutez les commandes dans PowerShell.

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## Confidentialité et licence

macOS conserve les réglages et clés API dans des fichiers JSON sous `~/.config/agentbar/`. Windows enregistre la langue et la disposition du panneau dans `%APPDATA%\agentBar` et les quotas Claude dans `%LOCALAPPDATA%\agentBar`. Gardez ces fichiers et leurs sauvegardes privés. Le décompte est local. Les requêtes sont envoyées au service concerné ou à l’adresse configurée. Utilisez uniquement des commandes fiables.

[Licence MIT](../../LICENSE) · [Guide Windows](../../Windows/README.md) · [Services](../../docs/PROVIDER_GUIDE.md) · [Architecture](../../docs/ARCHITECTURE.md) · [Tests](../../docs/TESTING.md) · [Contribuer](../../CONTRIBUTING.md) · [Historique](../../CHANGELOG.md)
