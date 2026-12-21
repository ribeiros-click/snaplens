# Ficha da Mac App Store — SnapLens (rascunho para revisão)

Limites da Apple entre parênteses. Idioma principal: Português (Brasil). Depois dá para adicionar en, es, it e zh-Hans.

## Informações do app

- **Nome** (30): SnapLens
- **Subtítulo** (30): Capture, anote, leia e compartilhe
- **Categoria principal:** Produtividade · **Secundária:** Utilidades
- **Preço:** Gratuito, todos os países
- **URL de suporte:** https://lens.ribeiros.click/contato?lang=pt-BR
- **URL de marketing:** https://lens.ribeiros.click/
- **URL da política de privacidade:** https://lens.ribeiros.click/politicas/privacidade.html
- **Copyright:** © 2026 José Junior

## Texto promocional (170)

Novo: descreva capturas com a Apple Intelligence, grátis e no próprio Mac, e leia QR Codes (links, Wi-Fi, Pix, contatos) com um atalho.

## Descrição (4000)

SnapLens é o canivete suíço de screenshots do Mac: fica na barra de menus e resolve capturar, anotar, extrair texto e compartilhar sem trocar de app e sem criar conta.

CAPTURA NA HORA
• Região ou tela inteira por atalho global. A tela congela, você seleciona, ajusta com as alças ou move com as setas.
• Print anônimo: selecione, anote e copie sem salvar nada na Biblioteca.
• Menu rápido: um atalho abre todas as ações onde está o mouse, em grade, anel ou pizza.

ANOTAÇÕES
• Retângulo, elipse, linha, seta, caneta e texto, em sete cores, com desfazer. Tudo dentro da própria captura.

TEXTO E QR CODE NO PRÓPRIO MAC
• OCR com o framework Vision da Apple: copie o texto de qualquer parte da tela. Nada sai do seu Mac.
• Tradução offline para nove idiomas.
• Leitura de QR Code: links, redes Wi-Fi (com a senha), Pix copia e cola, e-mail, telefone e contatos. Links só abrem quando você manda.

IA E BUSCA VISUAL
• Descreva uma imagem com Claude, OpenAI, DeepSeek ou qualquer endpoint compatível (inclusive Ollama local), usando a sua própria chave. Sem chave, a descrição é feita pela Apple Intelligence no próprio Mac (macOS 26 ou posterior), de graça e offline.
• Busque com o Google Lens qualquer coisa que aparecer na tela.

GRAVAÇÃO DE TELA
• MP4 com áudio do sistema e/ou microfone, com cronômetro na barra de menus.

COMPARTILHAMENTO SEM CONTA
• Um clique envia a imagem e copia um link público. Escolha a validade (1 dia, 5 dias, quantos dias quiser ou sem expirar) ou visualização única, que se apaga na primeira abertura.
• Você recebe um token de exclusão para apagar a imagem de qualquer lugar, ou revoga pela Biblioteca.
• Ou salve no seu Google Drive, com backup automático e sincronização da Biblioteca entre computadores.

BIBLIOTECA
• Screenshots, gravações, textos copiados, OCR e descrições num só lugar, com busca e exportação.

PRIVADO POR PADRÃO
• Sem telemetria e sem conta. Chaves de API ficam no Keychain. Conteúdo marcado como confidencial na área de transferência (gerenciadores de senha) é ignorado.

## Palavras-chave (100, separadas por vírgula, sem espaço)

screenshot,print,captura,OCR,texto,anotar,QR code,gravar tela,compartilhar,link,Lens,IA

## Notas para a revisão da Apple

SnapLens fica na barra de menus (sem ícone no Dock). Clique no ícone da lente na barra de menus para ver as ações. A primeira captura pede a permissão de Gravação de Tela (Ajustes do Sistema → Privacidade e Segurança).
Não há login. O compartilhamento envia a imagem para nosso servidor (lens.ribeiros.click) só quando o usuário clica em Compartilhar. Cada link pode ser apagado com o token de exclusão, e qualquer pessoa pode denunciar conteúdo em https://lens.ribeiros.click/contato?assunto=denuncia.
Google Drive e provedores de IA são opcionais e usam a conta e a chave do próprio usuário.

## Privacidade do app (questionário "Privacidade do app")

**Coleta dados?** Sim, apenas:

| Tipo | Ligado ao usuário? | Rastreamento? | Finalidade |
|---|---|---|---|
| Conteúdo do usuário → Fotos ou vídeos (imagem enviada ao clicar em Compartilhar ou Google Lens) | Não | Não | Funcionalidade do app |

Não declarar como coleta pelo desenvolvedor:
- Google Drive: vai para a conta do próprio usuário; o desenvolvedor não tem acesso.
- Descrever com IA: a imagem vai direto do Mac ao provedor escolhido pelo usuário, com a chave dele. **(A confirmar: a Apple pode considerar terceiro. Se preferir declarar, use "Fotos ou vídeos · Não ligado · Funcionalidade do app".)**
- IP para limite de abuso: apagado em 1 hora e não ligado à pessoa.

## Classificação etária

Todas as perguntas "Nenhum", exceto **Conteúdo gerado por usuários / acesso irrestrito à web: Sim** (links públicos abertos no navegador). Resultado esperado: 4+ ou 9+ conforme o questionário atual.

## Prints (macOS: 1280×800, 1440×900, 2560×1600 ou 2880×1800)

Gerar com `SnapLens --render-shots <pasta>` (os mesmos do site) e redimensionar para 2880×1800.
