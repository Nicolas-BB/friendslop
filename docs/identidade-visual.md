# Guia de identidade visual

A referência principal para personagens, objetos, móveis, equipamentos, cenários e telas do jogo. O texto é do guia que o usuário escreveu, sem os links das imagens de exemplo, que são de outros sites (H5-A).

**A regra principal: simplicidade nas formas, personalidade nos detalhes.** Tudo deve parecer feito pelo mesmo estúdio, dentro do mesmo universo.

## 1. Direção geral

Um universo 3D cartoon, fofo, descontraído e com aparência de brinquedo, divertido e acolhedor.

- **Personalidade:** divertido, amigável, descontraído e levemente exagerado.
- **Formas:** arredondadas, simples, compactas e com poucos ângulos agressivos.
- **Proporções:** levemente exageradas, privilegiando silhuetas reconhecíveis.
- **Materiais:** suaves, foscos ou com brilho sutil, lembrando plástico, borracha, tecido e madeira estilizada.
- **Detalhamento:** moderado. Os elementos principais são simples; roupas, acessórios e pequenos objetos podem ter mais detalhes.
- **Realismo:** nada fotográfico. A intenção é um mundo com aparência de brinquedo físico.

## 2. Personagens

**Cabeça:** esfera perfeita, grande em relação ao corpo, lisa e uniforme, sem anatomia facial em 3D.

**Rosto:** desenhado em 2D sobre a esfera. Olhos, sobrancelhas e boca muito expressivos, com expressões exageradas, reconhecíveis à distância e com poucos elementos.

**Corpo:** pequeno em relação à cabeça, tronco compacto, braços e pernas curtos e arredondados, sem músculos nem detalhes realistas.

**Roupas e acessórios:** mais detalhados que o corpo. Roupas casuais e variadas, com dobras, costuras, bolsos e estampas estilizados. Silhuetas e cores ajudam a diferenciar os personagens.

## 3. Objetos, móveis e equipamentos

- Priorizar formas geométricas simples e arredondadas.
- Evitar quinas muito afiadas e detalhes mecânicos desnecessários.
- Usar proporções levemente exageradas, para melhorar a leitura.
- Manter os elementos funcionais reconhecíveis.
- Criar detalhes suficientes para dar personalidade, sem sobrecarregar.
- Botões, puxadores, telas e encaixes seguem a mesma linguagem.

**Exemplo:** um computador é reconhecível como computador, mas com monitor, teclado e mouse simplificados, bordas arredondadas e aparência de brinquedo.

## 4. Materiais e texturas

| Material | Aparência desejada |
| --- | --- |
| Plástico | Fosco, suave, com brilho discreto |
| Madeira | Simplificada, com textura sutil |
| Tecido | Macio, com dobras estilizadas |
| Metal | Suave, sem reflexos exagerados |
| Vidro | Limpo, simplificado e pouco reflexivo |
| Borracha | Fosca, com aparência macia |

Evitar texturas fotográficas, sujeira e desgaste realistas, reflexos metálicos intensos, superfícies muito brilhantes, ruído visual e microdetalhes.

## 5. Cores

- Cores vivas, mas não excessivamente saturadas.
- Tons pastéis e cores intermediárias podem ser combinados.
- Contraste suficiente para separar os objetos e seus componentes.
- Evitar aparência infantil demais ou neon em tudo.
- Cada objeto pode ter a própria paleta. A consistência vem principalmente das formas, dos materiais, das proporções e da iluminação.

## 6. Iluminação

Luz de estúdio suave e difusa, sombras macias e bem definidas, escurecimento discreto nos cantos (*ambient occlusion*), reflexos controlados e boa separação entre o objeto e o fundo.

## 7. Imagens de referência para modelar

1. Mostrar o objeto inteiro, sem cortes, centralizado.
2. Usar perspectiva de três quartos, com a frente e a lateral visíveis.
3. Usar fundo neutro e iluminação de estúdio.
4. Não acrescentar personagens ou objetos que não foram pedidos.
5. Priorizar uma silhueta clara e componentes fáceis de identificar.

## 8. Prompt-base para gerar referências

Trocar o trecho entre colchetes pela descrição do objeto.

> Create a **[DESCRIBE THE ASSET HERE]** in a consistent stylized 3D cartoon toy-like art style.
>
> **Art direction:** Cute, playful, friendly and slightly exaggerated proportions. Simple geometric shapes with soft, rounded edges and compact silhouettes. The design should feel like a physical collectible toy rather than a realistic object.
>
> **Shape language:** Smooth rounded forms, simplified geometry, soft corners, minimal unnecessary complexity and easily recognizable silhouettes.
>
> **Materials:** Soft matte plastic, subtle smooth fabric, simplified wood and gentle material variation. Avoid photorealistic textures, excessive reflections and complex surface details.
>
> **Visual quality:** High-quality stylized 3D modeling, soft studio lighting, gentle shadows, subtle ambient occlusion and clean material definition.
>
> **Consistency:** The asset must look like it belongs to the same cute stylized 3D game universe as characters with perfectly spherical heads, expressive flat 2D cartoon faces, small simplified bodies and detailed casual clothing.
>
> **Presentation:** Show the complete asset, centered, in a wide three-quarter view, with a neutral background. Keep all important parts visible and avoid cropping.
>
> **Important:** Maintain a balance between simple shapes and recognizable details. Do not use photorealism, realistic anatomy, sharp aggressive geometry or overly complex textures.

## 9. O que evitar

- Realismo fotográfico
- Geometria excessivamente angular
- Texturas realistas e desgaste excessivo
- Anatomia realista nos personagens

## No projeto

- As peças são feitas só com o Godot (J2-B). Para caixas de cantos redondos, usar a `RoundedBoxMesh`, em `game/shapes/`.
- As salas são feitas com blocos (`Block`, em `game/shapes/`), que já trazem o rodapé, nas cenas `game/agency/agency.tscn` e `lobby.tscn`. Janelas, grades e escadas têm peças próprias na mesma pasta dos blocos.
- As cores da agência são bege nas paredes, grafite nas estruturas, madeira clara nos detalhes e verde nas plantas e na marca, com luz quente de fim de tarde (MP3-A).
- Os móveis ficam em `game/agency/furniture/`, com os materiais que eles dividem, e o lugar de cada um está na cena `game/agency/furnishing.tscn`. O que é solto fica em `Props`, na `main.tscn`.
- Cada mapa é uma cena que herda da `game/room.tscn`, onde está tudo o que os mapas têm em comum: o jogador, a filmadora, a rede, os avisos e o céu. A agência é a `game/main.tscn`, e as missões ficam em `game/missions/`. Um mapa novo precisa de um carro (`game/agency/car.tscn`), de um `EditingComputer`, do nome na lista de `game/network/travel.gd` e da fachada dele em `game/menu/trip_stage.tscn`, a rua da viagem. Tudo o que é solto fica a até 65 m do centro, e um mapa tem no máximo 37 objetos soltos, com a filmadora, para caberem numa mensagem de rede só.
- O bairro fica em `game/missions/neighborhood/`: `map.tscn` tem o que é fixo, uma área por nó, e `neighborhood.tscn` tem o carro, o notebook e os objetos soltos. Os prédios são a peça `Building`, em `game/shapes/`: recebe o tamanho, os andares e as portas, e monta sozinha as paredes, as janelas e as escadas até o telhado (BA2). As placas das esquinas são a `StreetSign` (BA3-A).
- Os cosméticos ficam em `game/player/cosmetics/`, uma cena por peça, com a origem no centro da cabeça. As peças presas ao corpo, como as mochilas, têm a origem do tronco e a marca `on_torso` nos metadados da cena. Nenhuma peça usa marca de outra empresa (RF3-A). O que recebe a cor escolhida tem o nome começando com `Main`. No cabelo, `Loose` só aparece sem chapéu por cima, e `Tucked` só com ele. A lista das peças está em `game/player/outfit.gd`, e os nomes delas na tela, em `game/agency/wardrobe_screen.gd`.
- Os cabelos são feitos de mechas grossas, com a `LocksMesh`, em `game/shapes/`: ela recebe o comprimento, a grossura, o lado da risca e a onda ou o cacho, e desenha todas as mechas numa peça só. Debaixo de boné e gorro, a medida `highest` corta o que passaria da aba, e o resto continua caindo (CB5-A). Num cabelo preso, a peça fica inclinada, e as mechas saem do lugar do coque ou do rabo. Os cabelos arrepiados usam tufos pontudos, com a `SpikesMesh`. O cabelo raspado (`MainShaved`) tem um material meio transparente, para a pele aparecer por baixo em qualquer cor.
- Uma peça nova entra sempre no fim da lista em `outfit.gd`, porque a roupa salva guarda a posição dela na lista. A ordem dos cartões na tela é outra lista, `order`, em `wardrobe_screen.gd`.
- Os acessórios de cabeça são feitos para o cabelo mais alto e descem quando há menos cabelo. As marcas `bald_position` e `bald_scale`, nos metadados de cada parte, dizem o lugar e o tamanho dela na cabeça careca. Um cabelo baixo tem a marca `height`, de 0 a 1; sem ela, vale 1. Bonés e gorros apertam o cabelo, então só mudam na cabeça careca.
- As roupas de cima ficam em `game/player/cosmetics/tops/` e herdam de `tee_base.tscn` (camiseta), de `hoodie_print_base.tscn` (moletom) ou de `jacket_base.tscn` (jaqueta aberta). Uma roupa grossa tem a marca `thickness` nos metadados, que afasta as mochilas e as correntes. A estampa é um SVG de fundo transparente no material do `MainBody`, sobre a cor escolhida. As estampas claras têm contorno escuro, para aparecerem em qualquer cor. O nó `Sleeve` é a manga, repetida nos dois braços e nas mãos em primeira pessoa. O que tem a marca `own_color` nos metadados mantém a própria cor.
- As partes de baixo ficam em `game/player/cosmetics/bottoms/` e herdam de `shorts.tscn` (lisa), de `shorts_cord_base.tscn` (com cordão), de `jogger_base.tscn` (com punho) ou de `shorts_belt_base.tscn` (com cinto). A fivela, o bolso com aba e o rasgo são cenas próprias na mesma pasta, para repetir. A cintura tem a origem do corpo. Os nós `LeftLeg` e `RightLeg` têm a origem do quadril e vão para as pernas, para balançarem com elas.
- Os calçados ficam em `game/player/cosmetics/shoes/`, uma cena por pé, com a origem no chão e a ponta em +Z. Os dois pés são iguais, com o desenho dos dois lados. Os tênis herdam de `sneaker_base.tscn` (cano baixo), de `high_top_base.tscn` (cano alto) ou de `high_top_panel_base.tscn` (cano alto com lateral branca), e as botas, de `boot_base.tscn`.
- A tela de personalização fotografa cada peça sozinha (`game/agency/piece_photos.gd`), então uma peça nova não precisa de imagem: só do nome dela, em `wardrobe_screen.gd`. O closet do fundo é a cena `game/agency/dressing_room.tscn`.
- Nenhuma peça pode ter partes escondidas (`visible = false`): o replay copiaria e mostraria essas partes.
- O logo da agência é o "RD" do Referência Apocalíptica: completo em lugares grandes e só as letras em objetos pequenos (H2-A).
- As cores e as formas dos menus ficam num arquivo só, `game/menu/theme.tres`: fundo quase preto, painéis grafite de cantos redondos com borda fina, texto claro e verde na ação principal. Uma tela nova usa esse tema e escolhe o tipo do botão: `MainButton` (verde, um por tela), o comum (grafite), `BackButton` (só o contorno verde), `ChoiceButton` (aba, que fica verde quando é a escolhida), `CardButton` (cartão com foto, que ganha a borda verde) ou `DangerButton` (vermelho, para gravar e apagar). Os ícones ficam em `game/menu/icons/`.
- Um aviso durante o jogo é uma etiqueta escura no alto da tela (`HintPanel`). A tecla é desenhada pela `KeyTip`, em `game/menu/key_tip.gd`: ela recebe as teclas e o que elas fazem.
- O logo do jogo é o "PostIt" (`game/menu/logo.svg`), que aparece nos menus. O "RD" é o da agência, dentro do mundo do jogo (ME2-A).
- A foto da tela de carregamento é tirada pela cena `tools/loading_picture.tscn`, que não vai no `.exe`. Se o carro ou os bonecos mudarem, rodar `<godot> --path . res://tools/loading_picture.tscn` e importar o projeto. As dicas ficam em `game/menu/loading_screen.gd`.
- As telas são desenhadas para uma janela de 1152 × 648 e crescem ou diminuem junto com ela.
- Os textos dentro do jogo ficam em português.
