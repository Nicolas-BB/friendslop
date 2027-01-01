# Decisões

O que já foi decidido, com o código usado na conversa. Os códigos aparecem também nos comentários do código e nunca são renumerados. São de 2026-12-30, menos a L9, a BC4, as EF, as AG, as MP, as GA, a PX1, as CS, as RF, as PS, as PI, as PB, as CA, as UI, as ME, as CB, as TP, as TC, as ED, as MS, as VG, as PR, as NV, as BA, as FI, as CO e as PE, de 2026-12-31, e as EN, de 2027-01-01.

## Base do jogo

| Código | Decisão |
|---|---|
| D1-A | O objetivo é aprender e jogar com amigos. |
| D2-A | Godot com GDScript. |
| D3-B | A gravação é um replay: o jogo anota onde tudo estava e reencena depois. |
| D4-B | O editor tem espaços de roteiro para encaixar cenas. |
| D5-A | Primeiro um protótipo para um jogador; o multiplayer vem depois. |

## Jogador e física

| Código | Decisão |
|---|---|
| P1-A | Primeira pessoa. |
| F1-A | Física por cima: o controle é firme, e o corpo e as mãos balançam. |
| F2-A | Objetos segurados por uma mola invisível. |
| T4-C | O caos vem dos objetos com física e do tombo do boneco. |
| Q1-A | `F` derruba o próprio boneco. |
| Q2-B | Pancada forte de objeto e queda alta também derrubam. |
| Q3-A | Durante o tombo, a visão é a da cabeça rolando. |
| Q4-B | Levanta com `F` de novo, depois de pelo menos 1 segundo no chão. |
| O1-A | Objetos leves ficam perto das mãos; as caixas ficam longe, para não tapar a visão. |
| O2 | O objeto na mão tem um atraso curto, quase imperceptível: só o bastante para dar a sensação de física. Vale para todos os jogadores, também com a internet lenta. |

## Filmadora

| Código | Decisão |
|---|---|
| P3 | Quem atua são os próprios jogadores. Sozinho, o jogador usa o tripé. |
| P4-A | Trechos de até 10 segundos, no máximo 6. |
| T1-A | A gravação começa com uma contagem de 3 segundos. |
| T2-A | Sem telinha de enquadramento durante a cena. |
| T3-A | Grava na mão e no tripé. |
| C1-A | A filmadora é um objeto com física, como os outros. |
| C2-A | O tripé é embutido: abre e fecha. |
| C3-A | O tripé pode tombar e continua gravando. |
| C4-B | Para aos 10 segundos ou apertando gravar de novo. |
| C5-B | A contagem vale só fora da mão; na mão, grava na hora. |
| C6 | Teclas: `E` grava, `T` abre e fecha o tripé, `C` olha pela câmera. |
| V1-A | Os trechos são assistidos na própria filmadora, em tela cheia. |
| V2-A | Dá para apagar um trecho enquanto assiste. |
| V3-A | `R` abre os trechos. |

## Comercial

| Código | Decisão |
|---|---|
| P2-A | Roteiro: mostrar o produto, alguém bebendo, algo dando errado. |
| P5-A | Sem nota do cliente por enquanto. |
| M1-A | A montagem é feita num computador da agência. |
| M2-A | O trecho entra inteiro na cena. |
| M3-A | Há um gesto de beber: segurar `Q` com a lata na mão. |
| N1-A | Produto "Refrigerante Bubbly", da "Bubbly Beverages". Só para o protótipo: existe uma marca real chamada *Bubly*. |
| N2-B | O comercial termina com uma tela com o nome do produto. |
| N3-A | Só dá para assistir com as 3 cenas preenchidas. |

## Projeto e rede

| Código | Decisão |
|---|---|
| G1-A | Repositório `friendslop`, na conta `Nicolas-BB`. Começou privado e ficou público em 2026-12-30. |
| Y1-A | O repositório foi aberto com o histórico como estava. Os commits novos usam o e-mail anônimo do GitHub. |
| Y2-A | Ao publicar uma release, o GitHub gera o `.exe` e o coloca na página dela, como no Referência Apocalíptica. |
| Y3-B | O agente publica a release, sempre depois do OK do usuário. |
| Z1 | Proteções do Referência Apocalíptica, mas sem CodeQL, pr-title e Dependabot, para o desenvolvimento ficar mais rápido: a `main` só recebe PR com o check `ci` verde, e segredos são bloqueados no envio. |
| G2-A | O jogo continua a partir do protótipo. |
| G3-B | A lista de tarefas fica em [afazeres.md](afazeres.md), e não no Linear. |
| R1-A | O anfitrião decide onde os objetos estão. |
| R2-A | Os amigos entram numa lista de partidas achadas na rede local; o IP digitado fica como alternativa. |
| R3-A | Até 4 jogadores. |
| S1-A | O jogo abre num menu simples: nome do jogador, criar partida, lista de partidas encontradas e campo de IP. Jogar sozinho é criar uma sala sem ninguém. Os textos são "Multiplayer" e "Criar sala", e não "Hospedar". |
| S2-B | Cada jogador escolhe o visual do boneco. A base é a mesma para todos, com vários cosméticos: roupas, calçados etc. |
| S3 | Nenhum nome aparece em cima dos bonecos. |
| S4-A | Os testes automáticos ficam no repositório, com o GUT, e rodam no GitHub a cada PR. |
| S5 | Os nomes aparecem numa pequena lista de jogadores, ao apertar `TAB`. |
| B1-A | Os bonecos se empurram, com esbarrões. Vem junto com o tombo em rede. |
| U1-A | Tela inicial com "Multiplayer" e "Sair". Em Multiplayer ficam o nome, "Criar sala", a lista de salas e o campo de IP. |
| U2-A | Cada sala aparece na lista com o nome de quem criou e quantos jogadores tem. |
| U3-A | O `Esc` abre um menu com "Continuar" e "Sair da sala". O jogo não pausa. |
| U4-A | O jogo lembra o nome e o último IP digitado. |
| U5-A | A escolha do visual fica num PR separado, depois do menu. |
| U6-A | Quem tem outra versão do jogo não entra, e recebe um aviso. |
| U7-A | O menu do `Esc` mostra o IP ao anfitrião, para os amigos que não acharem a sala na lista. |
| W1-A | O tombo em rede e os esbarrões vêm antes da escolha do visual. |
| W2-A | Só esbarrão forte derruba. Andar contra alguém só empurra, em qualquer velocidade (corrigido pela W6). |
| W3-A | O amigo caído pode ser agarrado e arrastado, como um objeto. Ele se solta ao levantar com `F`. |
| W4-A | Um amigo em pé não pode ser agarrado. |
| W5-A | São dois PRs: primeiro o tombo e os esbarrões, depois agarrar o amigo caído. |
| W6 | O corpo caído bate nos outros jogadores: dá para correr, se jogar com `F` e derrubar alguém. |
| X1-A | Um corpo parado no chão nunca derruba quem anda por cima. Só derruba enquanto está caindo ou deslizando do tombo. |
| X2-A | O corpo caído é pesado: quem anda contra ele o empurra devagar. Substituída por K4. |
| K1-A | O amigo caído pode ser arremessado com o botão direito, mais fraco que um objeto. O corpo arremessado pode derrubar os outros. |
| K2-A | O amigo caído é agarrado pela parte em que se mira: cabeça, tronco, braço ou perna. |
| K3-A | Mais de um jogador pode agarrar o mesmo amigo. |
| K4 | O corpo caído é leve: um jogador sozinho o levanta para o alto, e quem anda contra ele o empurra de verdade, sem atravessar. Solto do alto, bate em quem o segurava. |
| K5-B | Quem empurra o corpo caído não anda mais devagar. Com atraso na rede, dá para entrar nele por um instante. |
| K6-B | O corpo que bate em alguém com força suficiente derruba: solto do alto, inclusive em quem o segurava, ou balançado por quem o segura. Deitado no chão ou carregado no passo normal, não derruba. |
| FR1-A | Enquanto a filmadora e o computador não funcionam em rede, a tela avisa: "Por enquanto, só funciona com uma pessoa na sala". |
| FR2-A | A filmadora em rede vem logo depois dos sons do jogo, antes da voz no trecho. Muda a ordem da SOM5-A. |
| FR3-A | Qualquer jogador usa a filmadora, na mão ou mirando nela. |
| FR4-B | O anfitrião anota o trecho e o envia aos outros, então todos têm o mesmo, até quem entra depois. |
| FR5-A | Cada um assiste aos trechos na própria tela, quando quiser. |
| FR6-A | Só uma pessoa de cada vez olha pela câmera. |
| FR7-A | Qualquer jogador apaga um trecho, com a confirmação de sempre. O trecho some para todos. |
| FR8-A | O computador em rede fica para o PR seguinte. Até lá, ele continua com o aviso da FR1-A. |
| FR9-A | A versão 0.7.0 sai com os sons e o aviso, antes da filmadora em rede. |
| FR10-A | A versão 0.8.0 sai com a filmadora em rede e o ajuste do atraso dos objetos, antes do computador em rede. |
| CR1-A | Todos montam o comercial juntos, cada um na própria tela. Na mesma cena, vale a última troca. |
| CR2-A | O comercial abre na hora, em tela cheia, para a sala inteira. |
| CR3-A | O `Esc` sai do comercial só na tela de quem apertou. |
| CR4-A | Durante uma gravação, o botão de assistir fica bloqueado, com um aviso. |
| CR5-B | Quem usa o computador aparece para os outros com as mãos no teclado. Vem num PR separado, depois do computador em rede. |
| CR6-A | A versão 0.9.0 sai com o computador em rede, antes das mãos no teclado. |
| MT1-A | O boneco digita sem parar enquanto a tela do computador está aberta, com uma mão de cada vez. |
| MT2-A | Ao abrir o computador, o boneco desliza até a frente da mesa. Quem chega depois fica ao lado. |
| MT3-A | Sem o teclado na mesa, o boneco digita na mesa vazia, e o computador continua funcionando. |
| MT4-B | A versão 0.10.0 sai com a voz nos trechos, e não logo depois das mãos no teclado. |
| L1-B | O visual, por enquanto, é a cor da roupa e o tom de pele. |
| L2 | O visual é escolhido dentro da sala, num guarda-roupa que fica no lobby. |
| L3-A | Dois jogadores podem usar a mesma cor. |
| L4 | São 8 cores de roupa. |
| L5 | O lobby é a sala da agência: ali os jogadores interagem, trocam de roupa e escolhem a missão no PC. Prontos, eles entram no carro, que abre um carregamento, com um corte do carro saindo da agência e chegando ao destino. Assim, dois mapas nunca ficam carregados ao mesmo tempo. |
| L6-A | O guarda-roupa abre uma tela com o boneco girando e as opções. |
| L7-A | O primeiro visual é sorteado. Depois, o jogo lembra a última escolha. |
| L8 | São 6 tons de pele. |
| L9 | Na tela do guarda-roupa, o boneco fica parado, e clicar e arrastar gira ele. Vale no lugar do giro automático da L6-A. |
| PX1-B | Os cosméticos vêm antes da missão com o carro. |
| CS1-A | Dá para trocar cabelo, chapéu, óculos, parte de cima, parte de baixo e calçado. |
| CS2-A | Cerca de 4 peças por parte no começo, com "nenhum" em cabelo, chapéu e óculos. |
| CS3-A | Cada parte tem a própria cor, entre as 8 da L4 mais preto e branco. O cabelo tem cores próprias. |
| CS4-A | Todas as peças ficam liberadas desde o início. |
| CS5-A | O chapéu fica preso na cabeça, mesmo no tombo. |
| CS6-A | São dois PRs: primeiro a tela com abas, o cabelo, o chapéu e os óculos, e depois as roupas e os calçados. |
| CS7-A | A versão 0.15.0 sai com todos os cosméticos prontos, junto com as roupas e os calçados. |
| RF1-A | Os acessórios da imagem de referência vêm num PR próprio, antes das roupas e dos calçados. |
| RF2-A | Os acessórios ficam em quatro grupos: cabeça, óculos, pescoço e costas. Dá para usar uma peça de cada. |
| RF3-A | As formas e as cores são as da referência, com desenhos próprios: "RD", raio, estrela e carinha quadrada no lugar das marcas de outras empresas. |
| RF4-B | O capacete de obra, o chapéu de festa, a máscara de mergulho e o tapa-olho saem. |
| RF5-A | O jogador escolhe a cor da parte principal. Os detalhes têm cor fixa. |
| RF6-A | O skate é só enfeite, preso nas costas. |
| PS1-A | As 24 roupas de cima da imagem de referência entram em dois PRs: camisetas e moletons, depois jaquetas e as outras. O moletom liso continua. Vale no lugar da CS2-A. |
| PS2-A | As marcas de outras empresas e clubes viram desenhos próprios, como na RF3-A. |
| PS3-A | O jogador escolhe a cor do tecido. A estampa e os detalhes têm cor fixa. |
| PS4-A | A manga curta mostra o braço, também em primeira pessoa. Moletons e jaquetas têm manga comprida. |
| PS5-A | O primeiro visual sorteado também sorteia a roupa. |
| PS6-A | A parte de baixo e os calçados vêm num PR próprio, depois das roupas de cima. Até lá, o tênis tem a cor da roupa. |
| PI1-A | As partes de baixo da imagem de referência viram 20 modelos, porque alguns só mudam de cor, mais a bermuda lisa. São dois PRs: primeiro as estampadas, depois as que têm bolsos, cintos e tiras. |
| PI2-A | As marcas viram os mesmos desenhos próprios das roupas de cima: raio, carinha, estrela e balão. |
| PI3-A | O jogador escolhe a cor do tecido. A estampa, o cinto e as listras têm cor fixa. |
| PI4-A | O comprimento vai até perto do tênis, como na imagem, também na bermuda lisa. |
| PI5-A | O primeiro visual sorteado também sorteia a parte de baixo e a cor dela. |
| PI6-A | A aba "Roupa" passa a se chamar "Cima", e a nova é a "Baixo". |
| PI7-A | Os calçados vêm num PR próprio, depois das partes de baixo. |
| PB1-A | Na camuflada, o jogador escolhe a cor de base, e as manchas são tons dela. |
| PB2-A | No jeans, a cor também é livre. A costura e a barra dobrada têm cor fixa. |
| PB3-A | As tiras ficam presas na perna e se mexem com ela, sem física própria. |
| CA1-A | Os 20 calçados da imagem de referência viram 18 modelos, mais o tênis liso. As marcas viram desenhos próprios. |
| CA2-A | O jogador escolhe a cor da parte principal do calçado. A sola, o cadarço e os detalhes têm cor fixa. |
| CA3-A | O calçado é só visual e não muda o jeito de andar. |
| CA4-A | O primeiro visual sorteado também sorteia o calçado e a cor dele. |
| CA5-A | São dois PRs: primeiro a aba e os 13 tênis, depois as botas, o chinelo, o xadrez sem cadarço, o tamanco e o tênis de corrida. |
| CA6-A | O chinelo mostra uma meia branca. |
| UI1-A | Os calçados vêm antes dos menus, e a 0.15.0 sai com tudo. |
| UI2-A | Os menus vêm em dois PRs: primeiro o tema, o menu inicial, o menu do `Esc` e a lista de jogadores, depois a edição e os trechos. O guarda-roupa passou para o primeiro, a pedido do usuário. |
| UI3-A | Só entra nos menus o que funciona. XP, nível, moedas, corações e loja ficam de fora. |
| UI4-A | O fundo do menu inicial é o saguão em 3D, parecido com a imagem de referência. |
| UI5-A | A letra continua a mesma. |
| UI6-A | O guarda-roupa ganha painel escuro, e o cenário lilás continua atrás do boneco. O cenário mudou depois, na TP5-A. |
| UI7 | Onde o jogo parecer travado, entra uma tela de carregamento. |
| ME1-B | O jogo se chama "PostIt", mesmo com o risco de "Post-it" ser marca da 3M. |
| ME2-A | "RD" continua como o logo da agência. As duas barras da imagem de referência não são usadas. |
| ME3-A | "Jogar" abre a tela que se chamava "Multiplayer", com "Criar sala" e a lista de salas. Muda os textos da S1-A e da U1-A. |
| ME4-A | "Personalizar" abre a mesma tela do guarda-roupa, sem precisar de uma sala. |
| ME5-A | "Opções" tem o volume, a voz nos trechos e a tela cheia. |
| ME6-A | No menu inicial aparecem quatro bonecos: o do jogador, com a roupa escolhida, e três sorteados. As poses são simples, porque as mãos não têm dedos. |
| ME7-A | A tela de carregamento aparece ao abrir o jogo e ao entrar na sala, com o logo e uma barra verde, e some assim que tudo carrega. |
| CB1-A | Os 18 cabelos da imagem de referência entram, mais o "Nenhum". |
| CB2-A | Os 4 cabelos do começo são redesenhados e viram Liso Curto, Cacheado Curto, Coque e Liso Longo. Quem já usa um continua com o equivalente. |
| CB3-A | São dois PRs: primeiro os 9 lisos, cacheados e ondulados, depois os outros 9. |
| CB4-A | O cabelo é escolhido num cartão com a foto da cabeça. Com a TP4-A e a TP8-A, a foto vale para todas as peças, e o nome aparece com o mouse em cima. |
| CB5-A | Com boné ou gorro, a parte de cima do cabelo some, e o que cai para os lados e para trás continua. |
| CB6-A | A faixa do "Cabelo com Faixa" é sempre grafite. |
| CB7-A | A cabeça continua uma esfera lisa, sem as orelhas e os olhos brancos da imagem. |
| CB8-A | Os cabelos vêm antes da tela de carregamento, e a 0.15.0 sai com tudo. |
| TP1-A | A tela de personalização da imagem de referência vem antes dos cabelos, num PR só dela. |
| TP2-A | As abas são três: Visual (cima, baixo e calçado), Acessórios (cabeça, óculos, pescoço e costas) e Cabelos. Substitui as abas da CS1-A. |
| TP3-A | Cada peça continua com a própria cor. A faixa de baixo mostra a cor da pele e a da última peça clicada. |
| TP4-A | O próprio jogo tira as fotos das peças ao abrir a tela. |
| TP5-A | O fundo da tela é um closet escuro, com luz verde e o "RD". O móvel da agência continua como está. |
| TP6-A | A roupa só vale depois de "Salvar personagem". "Voltar" e `Esc` desfazem, e os colegas só veem a roupa salva. |
| TP7-A | A roda do mouse aproxima o boneco, e arrastar gira. |
| TP8-A | O nome da peça aparece ao parar o mouse no cartão. |
| TC1-A | O fundo da tela de carregamento é uma foto tirada do próprio jogo, guardada como PNG: o carro, quatro bonecos e a fachada da agência. |
| TC2-A | A tela de carregamento fica no mínimo 1,5 segundo, para não piscar. Muda a ME7-A, em que ela sumia assim que tudo carregava. |
| TC3-A | Aparece uma dica por vez, sorteada entre seis. |
| TC4-A | A janela e o `.exe` passam a se chamar "PostIt", num PR próprio. O repositório continua "friendslop", e a pasta das configurações não muda. |
| ED1-A | Na edição, o monitor e o post-it com o pedido do cliente continuam. O resto segue os menus: fundo quase preto com luz verde e painéis grafite. Muda as cores da TE3-A. |
| ED2-A | As três cenas continuam azul, roxa e laranja, num tom que combina com o fundo escuro. |
| ED3-A | Nos trechos, o vídeo ocupa a tela toda, com uma faixa escura embaixo: o nome do trecho, a barra verde e as teclas desenhadas. Antes de apagar, abre o cartão "Apagar este trecho?". Tudo continua pelo teclado. |
| ED4-A | Os avisos durante o jogo e o estado da filmadora viram uma etiqueta escura, com a tecla em destaque. |
| ED5-A | A edição tem o botão "Voltar (Esc)", que funciona com o mouse e com a tecla. |
| MS1-A | A primeira missão se passa numa praça com um quiosque de bebidas, ao ar livre. |
| MS2-A | São três PRs: a viagem, com um mapa simples de blocos; o cenário da praça; e a escolha da missão no PC. |
| MS3-A | O carro só sai quando todos estão dentro dele. |
| MS4-A | O comercial é montado na agência: a turma grava na missão, volta de carro com a filmadora e usa o PC de lá. Mudou com a VG1-B. |
| MS5-A | A missão não tem limite de tempo, por enquanto. |
| MS6-B | Dá para entrar na sala durante a missão, e quem chega aparece direto nela. |
| VG1-B | Os trechos da missão são assistidos e montados lá mesmo, num notebook perto do carro. Dois mapas nunca ficam carregados juntos. |
| VG2-A | Para entrar no carro, é só mirar nele e apertar `E`. O boneco some lá dentro, a câmera mostra o carro por fora e a tela diz "2 de 4 no carro". `E` de novo sai. |
| VG3-A | Quando o último entra, começa uma contagem de 3 segundos. Se alguém sair do carro, ela para. |
| VG4-A | O carregamento é a própria viagem: o carro sai de um lugar, anda pela rua e chega no outro, com a barra verde embaixo. |
| VG5-A | A filmadora vai sempre junto, no porta-malas. |
| VG6-A | Cada mapa começa arrumado a cada viagem. Os trechos, as cenas escolhidas e os efeitos continuam. |
| VG7-B | Todos entram no mapa novo ao mesmo tempo, esperando o PC mais lento. |
| PR1-A | O visual da missão parte de uma imagem de referência do usuário. |
| PR2 | As missões se passam em mapas grandes e gerais. Os pedidos dos clientes são difíceis: os jogadores precisam achar itens e lugares, ou fazer ações específicas, no mapa. Muda a MS1-A. |
| PR3-A | Quase tudo o que é pequeno dá para pegar e arremessar. |
| PR4 | Os mapas são muito interativos. Entram a fonte que faz escorregar, a máquina que solta latas e mais. |
| PR5-A | O carro ganha som de motor, num PR próprio, com candidatos CC0 do Freesound. |
| PR6-A | A versão 0.16.0 sai depois do cenário. |
| NV1-A | O primeiro mapa é um bairro: a praça no centro e, em volta, rua, mercadinho, obra, quadra e telhados. |
| NV2-A | O mapa tem cerca de 120 × 120 m. |
| NV3-A | O pedido é uma pista, que a turma precisa interpretar. |
| NV4-A | O jogo confere se cada cena cumpriu o pedido, pelo que o trecho guarda. |
| NV5-A | São três pedidos por missão, um para cada cena do comercial, sorteados de uma lista. |
| NV6-A | O cliente dá de 1 a 5 estrelas e comenta cada cena. |
| NV6-B | Não há nova tentativa: a turma decifra, assume que está certo e envia. Depois do envio, uma cena mostra os jogadores vendo o anúncio na TV, e em seguida vem a mensagem do cliente, com a bronca ou o elogio e as estrelas. |
| NV7 | As primeiras interações: fonte que faz escorregar, máquina que solta latas ao apanhar, hidrante que esguicha e empurra, cama elástica ou toldo que joga para o alto, carrinho de mercado que leva um colega e pombos que voam quando alguém corre. |
| NV8-A | A ordem é: o mapa grande em blocos, os pedidos, as interações e, por fim, o visual. Muda a MS2-A. |
| BA1-A | O bairro tem nove áreas separadas por ruas. Ao norte: obra, prédios e quadra. No meio: mercadinho, praça e parque. Ao sul: beco, chegada (com o carro e o notebook) e casas. |
| BA2 | Dá para entrar na maioria dos prédios. |
| BA3-A | Não há mapa na tela. Os jogadores se acham pelos pontos altos, como o guindaste e a caixa-d'água, e pelas placas das esquinas. |
| BA4-A | `Shift` corre. O boneco balança mais e cai se bater em alguma coisa. Vem num PR próprio. |
| FI1-A | O anúncio é assistido na agência: o envio leva todos de volta, sentados no sofá em frente à TV. A ideia era deixar o bairro carregado, escondido, só nessa hora. **Proposto:** levar na viagem apenas a aparência das 3 cenas, e assim o bairro fecha normalmente (VG1-B continua valendo). |
| FI2-A | Qualquer um pode enviar, mas todos precisam confirmar, porque a chance é uma só. |
| CO1-A | A corrida vai a 7 m/s. Andar continua a 4,5. |
| CO2-A | Correr contra parede, móvel fixo ou objeto pesado derruba. Os objetos leves saem voando. |
| CO3-A | Correr contra um colega derruba os dois. |
| CO4-A | Não há fôlego: o risco de cair é o preço de correr. |
| CO5-A | Dá para correr com coisas leves na mão, inclusive a filmadora. Cair derruba o que se carrega. |
| PE1-A | Cada pedido esconde de 2 a 3 partes: um objeto, um lugar e uma ação. |
| PE2-A | Tudo precisa aparecer na imagem, junto, por pelo menos 1 segundo e sem parede na frente. |
| PE3-A | Os pedidos ficam num papel que cada jogador abre com uma tecla, em qualquer lugar do mapa. |
| PE4-A | São 12 pedidos para começar. |
| PE5-A | Os pedidos mudam a cada viagem até o bairro. |
| PE6 | A lista e o tom das pistas, na tabela abaixo. O pato que já começava no lago saiu de lá, e o pedido 7 não é sorteado para quem joga sozinho. |
| PE7-A | A tecla `P` abre e fecha o papel. |
| PE8-A | A ordem não importa: cada pedido precisa aparecer numa cena do comercial. |
| EN1-A | Só dá para enviar com as 3 cenas preenchidas. |
| EN2-A | Alguém pede o envio no notebook, e cada um confirma com uma tecla, de onde estiver. Uma recusa ou 30 segundos sem todas as respostas cancelam. |
| EN3-A | `Y` confirma e `N` recusa. |
| EN4-A | Cada pedido vale 2 pontos se estiver certo e 1 se for "quase": o objeto certo apareceu, mas faltou o lugar ou a ação. No pedido 7, que não tem objeto, "quase" é carregar fora do parque. De 0 a 6 pontos, as estrelas são 1, 2, 2, 3, 4, 4 e 5. |
| EN5-A | O cliente comenta com humor e, no que não ficou certo, conta o que queria. |
| EN6-A | Na cena da TV, os bonecos aparecem no sofá, vistos de fora. A câmera se aproxima, e o anúncio ocupa a tela toda. No fim, volta ao sofá e chega a mensagem do cliente. |
| EN7-A | Depois das estrelas, todos ficam livres na agência. Entrar no carro começa uma missão nova, com outros pedidos e o bairro arrumado. |
| EN8-A | São dois PRs: primeiro o envio, a nota e a mensagem numa tela simples; depois, a cena da TV. |

Os pedidos (PE6). O jogador só lê a pista:

| Nº | Pista | O que precisa aparecer |
|---|---|---|
| 1 | Quero frescor nas alturas! | Alguém bebendo a lata num telhado |
| 2 | Nosso patinho merece férias. | O pato no lago do parque |
| 3 | Um produto de tirar o fôlego. | Alguém caído na quadra, com a bola |
| 4 | O café de quem constrói o futuro. | A caneca no alto da obra |
| 5 | Trabalhe onde quiser! | A cadeira de escritório ao lado da fonte |
| 6 | Segurança até na hora da música. | O cone no coreto |
| 7 | Um amigo para carregar você. | Alguém carregando um colega caído no parque |
| 8 | Tecnologia que decola. | O gabinete do PC no ar, jogado de um telhado |
| 9 | Sonhe alto. | Alguém caído num telhado, com a almofada |
| 10 | Tão rápido que ninguém viu. | Alguém correndo no beco com a lata na mão |
| 11 | Sinta-se em casa até nas compras. | O pufe dentro do mercadinho |
| 12 | Nossos preços estão pulando! | Alguém pulando no mercadinho, com uma caixa |

## Identidade visual

O estilo está em [identidade-visual.md](identidade-visual.md).

| Código | Decisão |
|---|---|
| J1-A | A arte nova vem em PRs próprios, depois do guarda-roupa que já funciona. |
| J2-B | Os modelos são feitos só com peças do Godot, sem Blender. |
| J3-A | O guarda-roupa e a tela dele vêm primeiro, como teste do estilo. Depois, a mesa do PC, a tela de edição e a sala. |
| J4-A | Primeiro o estilo novo, com as cores e peles de hoje. As peças de roupa novas vêm depois. |
| J5-A | Por enquanto, tudo é liberado, sem itens a desbloquear. |
| J6 | O logo da agência é o "RD" do Referência Apocalíptica. As barras inclinadas das imagens de referência não são usadas. |
| H1-A | As caixas de cantos redondos são desenhadas por um código do próprio jogo. |
| H2-A | O logo aparece completo em lugares grandes e só com as letras "RD" em objetos pequenos. |
| H3-A | O boneco muda num PR só dele, depois do guarda-roupa. O rosto é um desenho em 2D, com várias expressões, que reage ao que acontece: olha para quem está perto, se assusta com um impacto e fica com um X nos olhos enquanto está caído, entre outras. |
| H4 | O guarda-roupa é lilás, com portas sempre abertas, espelho sem reflexo de verdade, luz quente e a placa "VISUAL". As roupas dentro são enfeite. A tela tem a escolha marcada em verde e o boneco num pedestal. O painel claro do começo deu lugar ao escuro (UI6-A). |
| H5-A | O guia de estilo fica no repositório, sem os links das imagens. |
| I2-A | Olhos, sobrancelhas e boca são desenhos separados sobre a cabeça: os olhos se movem, e as peças se combinam em várias expressões. |
| I3 | As primeiras expressões: calmo, piscando de vez em quando; olhos que acompanham a pessoa mais próxima, a até 4 m e à frente; susto por 1 segundo, com impacto ou esbarrão forte; pânico ao cair de alto; X nos olhos enquanto está caído; esforço com caixa pesada; olhos fechados ao beber. |
| I4-A | O PC de cada jogador decide a própria expressão e avisa os outros, então todos veem a mesma. Ela também entra na gravação. |
| I5-A | O rosto vem num PR, e o corpo (moletom e tênis arredondados) em outro, logo depois. |
| E1 | O corpo é arredondado: moletom com capuz, cordões e bolso, braços e pernas curtos, mãos em bola com polegar e os mesmos tênis do guarda-roupa. Altura, cabeça, peso, velocidade e física do tombo não mudam. |
| E2-A | As mãos em primeira pessoa mudam junto, com polegar e manga arredondada. |
| E3-A | O short continua preto. |
| E4-A | A versão 0.5.0 sai depois do corpo novo. |
| E5 | A mão é só uma bola, sem polegar, no boneco e em primeira pessoa. Muda E1 e E2-A. |
| PC1-A | A mesa do PC vem num PR, e a tela de edição em outro, logo depois. |
| PC2-A | A mesa tem tampo de madeira laranja e pés escuros, monitor, teclado, mouse, caixas de som, gabinete com luz verde, luminária acesa, caneca "RD", planta e post-its. |
| PC3-C | Quase tudo na mesa é solto: dá para pegar e arremessar. |
| PC4-A | A cadeira rola quando alguém esbarra. Ainda não dá para sentar. |
| PC5-A | A tela de edição mostra os trechos com miniatura à esquerda, o vídeo grande à direita e, embaixo, uma linha do tempo com as 3 cenas. O pedido do cliente vira um post-it. As regras não mudam, e só entram botões que funcionam. |
| TE1-B | O trecho entra numa cena ao ser arrastado até ela. |
| TE2-A | O vídeo tem um botão de tocar e pausar e uma barra de tempo clicável. |
| TE3-A | A moldura do monitor ocupa quase a janela toda, com o pedido do cliente num post-it. |
| TE4-A | A versão 0.6.0 sai depois da tela de edição. |

## Sala da agência

| Código | Decisão |
|---|---|
| AG1-A | A sala da agência vem antes da missão com o carro e das roupas. |
| AG2-B | A agência é maior, com mais de uma sala. |
| AG3-A | Os objetos soltos de hoje (caixas, bola, lata) ficam na agência até a missão existir. |
| AG4-A | Os móveis grandes são fixos, e as coisas pequenas são soltas. |
| AG5-A | São 3 salas: o estúdio, a oeste, com o PC e o guarda-roupa; o descanso, a nordeste; e a garagem, a sudeste, com a vaga do carro (L5). |
| AG6-B | As passagens têm portas com física, que abrem quando empurradas. Dá para bater a porta em alguém. |
| AG7-A | Uma cor por sala: estúdio lilás claro, descanso creme com madeira, garagem cinza com faixa amarela. |
| AG8-B | Mobília completa. Fixos: sofá, mesa de centro, balcão com geladeira, estante, tapetes, placa com o logo "RD", quadro branco no estúdio, máquina de refrigerante e pebolim. Soltos: 2 almofadas, 2 canecas, 1 planta e pufes. |
| AG9-A | São dois PRs: primeiro paredes, cores, luz e portas; depois os móveis e os objetos. |
| MP1-A | O mapa é mais vivo e ambientado, como nas imagens de referência do usuário. O estúdio vira um saguão alto, e o descanso e a garagem continuam atrás das portas. |
| MP2-A | O saguão tem um mezanino, aonde se chega por uma escada. Cair de lá derruba o boneco. |
| MP3-A | A agência inteira usa bege, grafite, madeira clara e verde, inclusive o guarda-roupa. Substitui a AG7-A. |
| MP4-A | O logo "RD" aparece na parede, no balcão, no tapete e na bandeira, com cartazes em português. |
| MP5-A | O balcão da recepção fica vazio: qualquer jogador pode ficar atrás dele. |
| MP6-A | As salas do primeiro PR entram como base, e o visual muda nos seguintes. |
| AG10-A | A versão 0.13.0 sai depois da marca e dos móveis, sem esperar a garagem. |
| AG11-A | A versão 0.14.0 sai logo depois da garagem. |
| GA1-A | A garagem cresce para cerca de 10 × 9 m, com o teto mais alto, como na imagem de referência do usuário. |
| GA2-A | O portão da garagem fica aberto, com a cidade ao fundo e uma barreira invisível. |
| GA3-A | O carro verde já fica parado na plataforma. A viagem vem com a missão (L5). |

## Som

O trecho passa a ter som, e na tela de edição dá para gravar efeitos por cima dele com o próprio microfone.

| Código | Decisão |
|---|---|
| SOM1-B | O som do trecho tem a voz de quem joga e os sons do jogo. |
| SOM2-A | Na tela de edição, cada som gravado vira um bloco solto, que é arrastado na linha do tempo. |
| SOM3-A | Cada cena e cada efeito têm o próprio volume. |
| SOM4-A | O microfone só fica ligado enquanto se grava, com um aviso na tela. O som não sai do PC (corrigido pela VZ1-A). |
| SOM5-A | O som vem antes da sala da agência, em três PRs: sons do jogo, voz no trecho e efeitos na tela de edição. |
| VZ1-A | A voz vai dentro do trecho, só para quem está na sala, até para quem entra depois. Ela não fica salva no disco. |
| VZ2-A | O trecho tem a voz de todos na sala. Cada uma sai do boneco de quem falou, e quem está longe da filmadora soa mais baixo. |
| VZ3-B | O microfone começa ligado, e cada um desliga no menu do `Esc`. O jogo lembra a escolha. |
| VZ4-B | Enquanto o microfone grava, aparece só um ícone vermelho, sem texto. |
| VZ5-B | A boca do boneco vai mexer com a voz, num PR logo depois. |
| VZ6-A | A versão 0.10.0 sai logo depois da voz nos trechos, sem esperar a boca. |
| BC1-B | A boca mexe também na sala, enquanto a filmadora grava, e não só no trecho. |
| BC2-A | Uma boca aberta só, que abre mais quanto mais alta é a voz, como um fantoche. |
| BC3-A | A boca de quem fala aparece por cima de qualquer expressão. Os olhos e as sobrancelhas continuam com a emoção. |
| BC4-A | A versão 0.11.0 sai logo depois da boca, sem esperar os efeitos. |
| EF1-A | A linha do tempo mostra o comercial inteiro, com as 3 cenas em fila. Um efeito pode passar de uma cena para a outra. |
| EF2-A | O efeito é gravado enquanto o vídeo toca, mudo, e o bloco já cai no momento certo. |
| EF3-A | Ao trocar o trecho de uma cena, os efeitos ficam, presos à cena em que começam. |
| EF4-A | Cada efeito tem até 5 segundos, e cabem no máximo 12. |
| EF5-A | Todos podem mover, ajustar e apagar qualquer efeito. |
| EF6-A | São dois PRs: a linha do tempo com o volume das cenas, e depois a gravação dos efeitos. |
| EF7-A | A versão 0.12.0 sai com a gravação dos efeitos, e não logo depois da linha do tempo. |
| SJ1-A | Os sons do jogo vêm do Freesound, só com licença CC0. A lista está em [sons.md](sons.md). |
| SJ2-A | Primeiro o essencial: o boneco, as batidas dos objetos por força e por material, e as ações (arremessar, beber e o bipe da filmadora). |
| SJ3-A | O volume muda com a distância e a direção. No trecho, quem ouve é a filmadora. |
| SJ4-A | Um volume geral no menu do `Esc`, lembrado na próxima vez. |
| SJ5 | O agente procura os candidatos e baixa as prévias, e o usuário escolhe ouvindo. |
