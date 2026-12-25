<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <a href="README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <a href="README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="README.ko.md">한국어</a><br/>
  <a href="README.es.md">Español</a> &nbsp;·&nbsp; <a href="README.fr.md">Français</a> &nbsp;·&nbsp; <a href="README.de.md">Deutsch</a> &nbsp;·&nbsp; <strong>Português (Brasil)</strong> &nbsp;·&nbsp; <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  Veja quanto resta das suas cotas de programação com IA e quando elas serão renovadas, na barra de menus do macOS ou na bandeja do Windows.
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.0">v0.4.0</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.1">v0.4.1</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.1/agentBar-v0.4.1-guides.zip">Baixar guias offline e todas as capturas de tela · ZIP</a></p>
<!-- /offline-link -->

## Download e instalação

| Sistema | Download | Instalação |
| --- | --- | --- |
| Windows 10 / 11, versão portátil de prévia | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.1/agentBar-v0.4.1-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.1/agentBar-v0.4.1-windows-arm64.zip) | Escolha x64 para a maioria dos computadores Intel ou AMD e ARM64 para computadores Arm. Extraia o ZIP para uma pasta fixa e execute `agentBar.exe`. |
| macOS 14 ou posterior com Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-macos.zip) | Abra o DMG ou extraia o ZIP e arraste `agentBar.app` para Aplicativos. |

Confira o arquivo baixado com [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.1/SHA256SUMS.txt). O aplicativo para Windows não tem assinatura digital. A versão para Mac tem assinatura local e não passou pela notarização da Apple. Encerre a versão antiga antes de atualizar.

## Mudar para português

A interface inicial usa chinês simplificado. O aplicativo se lembra da sua escolha. Os links no topo desta página mudam apenas o idioma da documentação.

- **Windows** — Clique no ícone da bandeja, depois no globo no canto inferior esquerdo e selecione **Português (Brasil)**. [Ver idiomas](../../assets/windows/languages-pt-BR.png)
- **macOS** — Clique no ícone da barra de menus, abra a engrenagem e escolha 平台管理 → 界面语言 → Português (Brasil).

## Painel do Windows

Clique com o botão esquerdo ou direito no ícone da bandeja para ver o percentual disponível e o tempo até a renovação. Quando restam 10% ou menos, o valor fica vermelho. Abra um cartão para ver o horário local exato e as cotas de outros modelos. O painel segue o tema do sistema. Se a bandeja ficar indisponível, uma janela independente será aberta.

<p align="center">
  <a href="../../assets/windows/tray-pt-BR.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-pt-BR.png" width="46%" alt="Cotas no modo claro" /></a>
  <a href="../../assets/windows/tray-dark-pt-BR.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-dark-pt-BR.png" width="46%" alt="Cotas no modo escuro" /></a>
</p>

Capturas do aplicativo para Windows com dados de exemplo. [Detalhes por modelo](../../assets/windows/detail-pt-BR.png)

A atualização ocorre a cada três minutos. Para consultar imediatamente, use o botão no canto superior direito ou `F5`. Se a sessão expirar, entre novamente pelo terminal e atualize manualmente. Pressione `Esc` para voltar ou `F10` para abrir o menu padrão do Windows.

| Serviço | Primeiros passos |
| --- | --- |
| Codex | Instale a CLI do Codex com suporte a `app-server` e entre pelo terminal com a conta da sua assinatura. |
| Claude Code | Recomendamos a versão 2.1.80 ou posterior. Abra o cartão, selecione **Conectar cotas do Claude Code** e reinicie o Claude Code. Conclua uma conversa com uma assinatura compatível para receber os dados via `statusLine`. |
| Antigravity | Instale o agy 1.5.28 ou posterior com suporte a `agy login --status` e execute `agy login`. As cotas do Gemini e de grupos adicionais aparecem separadamente. |

Inclua as ferramentas no `PATH`. Se já existir outro comando na barra de status, a configuração será interrompida e o comando será preservado. Depois de conectar o Claude, mantenha o EXE no mesmo local. Desconecte a integração antes de excluí-lo. A prévia do Windows oferece suporte aos três serviços acima.

## Barra de menus do macOS

Um ícone na barra de menus, sem ocupar o Dock. Codex, Claude Code e Antigravity vêm ativados. O controle no canto inferior esquerdo alterna entre o percentual usado e o restante. A barra fica vermelha quando restam 20% ou menos.

- Clique no símbolo do serviço para consultar a origem, a hora da leitura e a última verificação ou atualizar apenas esse serviço. Se a conexão falhar, a leitura anterior fica cinza até expirar.
- Nos ajustes, altere a ordem dos serviços, oculte os que não foram detectados e escolha o tema claro, escuro ou do sistema. Para abrir ao iniciar a sessão, adicione o app aos itens de início do macOS.
- Os alertas vêm desativados. Quando ativados, cada cota com horário de renovação conhecido gera no máximo um alerta por período. Saldos em dinheiro e leituras antigas ou não verificadas ficam de fora.

### Antigravity e outros serviços

<p align="center">
  <a href="../../assets/macos/antigravity-pt-BR.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-pt-BR.png" alt="Exemplo de cotas do Antigravity no Mac com detalhes dos modelos e ajuda para entrar na conta" /></a>
</p>

Use `brew install --cask antigravity-cli` para instalar ou `brew upgrade --cask antigravity-cli` para atualizar. No Mac, o app usa `agy usage --json` do agy 1.5.22 ou posterior. O cartão principal prioriza o Gemini. Abra os detalhes para ver outros grupos. Falhas de rede geram novas tentativas automáticas. Se o serviço estiver pausado, copie o comando de login, execute-o no terminal e tente novamente no cartão. A atualização geral ignora serviços pausados. A chave da API do Gemini sozinha não fornece as cotas da assinatura.

| Serviço | Configuração no Mac |
| --- | --- |
| Codex | Entre na conta no computador. A consulta prioriza a conta e pode usar registros locais quando não há conexão. |
| Claude Code | Ative nos ajustes. O app faz uma cópia de `statusLine` e mantém a execução do comando anterior. O agentBar não envia mensagens por você. |
| DeepSeek | Informe a chave da API, teste o saldo, salve e ative o serviço. |
| Cursor / OpenCode | Configure uma chave de administração e um orçamento de referência ou um comando que retorne as cotas em JSON. |
| SiliconFlow, Kimi, OpenRouter e outros | Importe um modelo, uma API HTTP ou um comando. Teste antes de salvar. |

### Uso local de tokens

A tela de uso reúne sessões e arquivos do Codex e registros de projetos do Claude Code. Por padrão, mostra os últimos sete dias. Também é possível escolher hoje ou os últimos 30 dias. Clique em uma barra para ver um dia e clique de novo para voltar ao período inteiro. Expanda o serviço para ver os modelos. Os tokens em cache já fazem parte da entrada e são contados uma única vez. Contas locais podem ser somadas e a atividade de outros dispositivos pode ficar de fora, causando diferenças em relação à fatura. Ao desativar a contagem, o índice em memória é apagado e as consultas de cotas continuam.

[Temas](../../assets/ui-preview.png) · [Uso](../../assets/usage-light.png) · [Modelos](../../assets/usage-dark.png) · [Protótipo offline](../../docs/prototype.html)

## Diagnóstico e compilação

Estes comandos consultam os serviços ativos. Remova informações pessoais antes de compartilhar o resultado.

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

**macOS** requer as ferramentas de linha de comando da Apple com Swift 6.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

**Windows** requer Go 1.23 ou posterior. Execute no PowerShell.

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## Privacidade e licença

O macOS armazena configurações e chaves de API em arquivos JSON em `~/.config/agentbar/`. O Windows salva o idioma em `%APPDATA%\agentBar` e as cotas do Claude em `%LOCALAPPDATA%\agentBar`. Mantenha esses arquivos e backups em sigilo. O cálculo de uso é local. As solicitações de cotas vão para o serviço correspondente ou o endereço configurado. Use apenas comandos confiáveis.

[Licença MIT](../../LICENSE) · [Guia do Windows](../../Windows/README.md) · [Serviços](../../docs/PROVIDER_GUIDE.md) · [Arquitetura](../../docs/ARCHITECTURE.md) · [Testes](../../docs/TESTING.md) · [Como contribuir](../../CONTRIBUTING.md) · [Histórico](../../CHANGELOG.md)
