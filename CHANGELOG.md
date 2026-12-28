# Novidades do SnapLens

Cada PR que muda algo visível adiciona uma linha na seção da versão atual (a do arquivo `VERSION`).
O texto da seção vira as notas da release no GitHub, publicada a cada merge no `main`.

## 1.14.1
- **Correção:** no Windows, o instalador agora fecha o SnapLens que está aberto na bandeja antes de atualizar. Antes a atualização parava com o aviso de que não foi possível fechar os aplicativos e a versão antiga continuava instalada.

## 1.14
- **Novo:** no Mac com Apple Intelligence (macOS 26 ou posterior), “Descrever com IA” funciona sem chave de API: a descrição é feita pelo modelo da Apple no próprio Mac, de graça e sem enviar a imagem para a internet. Os provedores com chave própria (Claude, OpenAI, DeepSeek e personalizado) continuam disponíveis em Ajustes → IA.

## 1.13
- **Novo:** no Mac, o SnapLens agora é assinado e notarizado pela Apple: abre sem o aviso de “desenvolvedor não identificado”.
- **Novo:** menu rápido. Um atalho (⌃⌥M no Mac; Ctrl+Alt+M no Windows) abre, onde está o mouse, todas as opções com ícone e nome: seleção, print anônimo, tela inteira, copiar texto, descrever, Google Lens, QR Code, gravar e Biblioteca. Escolha com um clique ou com as teclas 1–9; Esc fecha. Três estilos em Ajustes → Atalhos: grade (padrão), anel e pizza.
- **Novo:** leitura de QR Code (⌃⌥Q no Mac; Ctrl+Alt+Shift+Q no Windows, ou pelo menu rápido): selecione o código e o SnapLens mostra e copia o conteúdo, reconhecendo links, redes Wi-Fi (com a senha), Pix copia e cola, e-mail, telefone e contatos. A leitura é feita no próprio computador, e links só abrem se você clicar em “Abrir”.
- **Correção:** conexão expirada com o Google Drive mostra “Reconectar…” em Ajustes e pausa novas tentativas até um novo login, preservando a pasta e as preferências de backup e sincronização.
- **Correção:** falhas temporárias de backup e sincronização respeitam um intervalo progressivo entre tentativas; a reconexão retoma os envios pendentes.
- **Diagnóstico:** log identifica versão e build, suspensão e retomada do Mac e recuperação da interface; o painel Sobre mostra a versão instalada.
- **Correção:** o monitor de diagnóstico não encerra mais o aplicativo ao detectar uma pausa prolongada, evitando fechamentos inesperados após suspensão ou atrasos na interface do macOS.
- **Novo:** Print anônimo no menu e por atalho (⌃⌥⇧P no Mac; Ctrl+Alt+Shift+P no Windows): selecione, anote e copie sem salvar na Biblioteca, fazer backup ou sincronizar. A cópia recebe marcadores de privacidade na área de transferência.
- **Correção:** links de visualização única são consumidos de forma atômica, sem cache; a primeira entrega remove o arquivo do servidor. Consultas HEAD não consomem o link, e a imagem é omitida dos metadados de prévia social.
- **Correção:** itens recebidos por sincronização e apagados localmente não reaparecem, inclusive após reiniciar o app.
- **Correção:** falhas ao salvar arquivos ou o índice da Biblioteca são informadas e não publicam itens incompletos nem notificam backup/sincronização de uma inserção que falhou.
- **Correção:** compartilhar preserva os metadados atualizados de backup e sincronização, e não restaura itens apagados durante o envio.

## 1.12.2
- **Correção:** as abas dos Ajustes ficavam por cima dos botões da janela no macOS 26; agora ficam no topo do conteúdo, iguais em qualquer versão do macOS.

## 1.12.1
- **Correção:** um item recebido de outro computador e apagado aqui não volta mais na sincronização seguinte (Mac e Windows).
- **Correção:** as abas dos Ajustes ficavam escondidas atrás de “»” no macOS 26.
- **Correção:** a tela Sobre mostra a versão instalada (no Mac aparecia sempre 1.0) e descreve os recursos atuais.

## 1.12
- **Novo:** sincronizar a Biblioteca entre computadores. Ligue em Ajustes → Compartilhar em cada Mac ou PC conectado à mesma conta do Google Drive: as capturas e textos dos últimos dias (você escolhe de 1 a 90) aparecem em todos, com o nome do computador de origem. Vídeos são opcionais. Apagar num computador não apaga nos outros.

## 1.11
- **Novo:** aviso de versão nova. O SnapLens consulta a página de versões uma vez por dia e mostra “SnapLens X disponível — baixar” no menu (Mac e Windows). Dá para verificar na hora em “Verificar atualizações…” ou desligar em Ajustes → Geral.
- **Site:** textos e prints atualizados (Google Lens, Google Drive, backup, abas dos Ajustes); a política de privacidade passa a cobrir o Google Drive, o Google Lens, o Windows e a verificação de atualizações.
- **Releases:** notas de versão em português, a partir deste arquivo.

## 1.10
- **Novo:** buscar com Google Lens — selecione algo na tela (⌃⌥L / Ctrl+Alt+L) e o Google Lens abre com produtos parecidos, lojas e preços.
- **Novo:** salvar no Google Drive — escolha “Salvar em” ao compartilhar; a pasta de destino é escolhida no seletor do Google.
- **Novo:** backup automático da Biblioteca no Google Drive (screenshots, gravações e textos).
- **Novo:** Ajustes em abas; provedores de IA adicionados sob demanda (até 4).
- **Novo:** o SnapLens inicia com o macOS por padrão.
