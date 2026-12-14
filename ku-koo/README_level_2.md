# Nível 2 · a ilha

Cena: `Scenes/Level2/level_2_ilha.tscn` (script `Scripts/Level2/level_2_ilha.gd`, que estende `LevelFlow`).
O nível 1 carrega este nível quando acaba (`next_level`).

## Resolução
O viewport base passou a 1920x1080 (stretch `canvas_items`, aspect `expand`).
O zoom das câmaras subiu ×5/3, por isso o mundo continua enquadrado como antes.
O HUD e as legendas também foram escalados ×5/3.

## Sequência
1. O pombo começa no chão, na lama, junto à parede da esquerda (prédio feito com duas paredes do kit empilhadas, `Lane/Backdrop/LeftBuilding`); tenta voar duas vezes e falha, e olha para as asas.
2. A mulher demonstra a corda da persiana a ser presa no gancho.
3. No portão, o vizinho procura as chaves: "Onde é que eu pus as chaves?".
4. Empurra o tamanco até ao tanque, sobe ao telhado do anexo e leva as chaves ao vizinho, que abre o portão e sobe as escadas.
5. Na varanda, puxa a corda da persiana do Sr. João. Ao largar, ele grita "Xô!". Depois de 2 quedas aparece a dica do gancho.
6. Quando a persiana fica presa, o pombo entra no quarto e ouve a conversa com o Sr. João.
7. Na cozinha, sobe pelo lava-loiça, pela panela e pelos pratos (que abanam e deitam o pombo abaixo se ficar parado), e empurra a janela.
8. No telhado da fábrica, o telhado cede, o ecrã faz fade e aparece o cartão de fim.

## Arte da Drive (integrada em dezembro de 2026)
Os PNG da Drive estão copiados sem alterações (byte a byte) e só são posicionados/escalados com nós.
- **Cenário** (`Assets/Sprites/Level2/`): camada de fundo `FarLayer/far_layer_painting.png`; fachadas montadas com as peças do kit
  `HouseFronts/` (Walls, Tiles, Awnings, Signs, Sills, Doors, Windows); portão, escadas e varanda (`gate/stairs/balcony.png`,
  as escadas e a varanda partilham a mesma tela e por isso a colisão das escadas foi ajustada à pintura); tanque (`tank_details.png`);
  anexo/WC (`toilet.png`); chão em calçada (`Ground/cobbles.png`, repetido) com lama, poças e pegadas.
- **Quarto do Sr. João:** `Rooms/room_sr_j.png` (cama, frascos, jornal já pintados) e o poste `Rooms/hall_part.png` à frente do pombo.
- **Adereços:** tamanco e chaves (`Props/`), brilho das chaves (`Effects/glint.png`), pena das marcas (`Effects/wayfinding_marks.png`),
  telhado partido (`Effects/roof_collapse.png`, aparece quando o telhado cede), fumo (`Effects/florest_steam.png`).
- **Janelas:** `Window1` é a janela escura por trás; `Window2` (persianas fechadas, com roldana e corda) é a parte que sobe com a corda;
  `Window3` (acesa) está por cima dela e aparece quando a luz entra.
- **Personagens** (`Assets/Sprites/Characters/`): lavadeira, vizinho, Sr. João, transeuntes. Cada um tem um `SpriteFrames` com os
  pés de cada frame medidos (metadata `anchors`); `AnchoredSprite` usa-os para pôr os pés na origem. `Actor` toca idle/walk e
  cough/look/reach/rattle/shout quando existem. `AdultMan` está no `townsperson.tscn`; `AdultWoman` tem frames prontos mas não está colocada.
- **Pombo a olhar para as asas:** `Pigeon/Wingscut/broken_wings.png` aparece por cima do jogo no momento das asas.
- Importados mas não usados: `FarLayer/skyclean.png` e `greysky.png` (a pintura do fundo já tem céu), `HouseFronts/Tiles/edgar_tile.png`,
  `Props/shutters_with_rope.png` e `Props/rope.png`.

## Organização da cena (dezembro de 2026)
- Cada objeto com vários nós está agrupado num `Node2D` com a origem no próprio objeto, para se mover inteiro no editor:
  `Lane/Basket` (arte + tampo + ninho), `Lane/Tank` (arte + tampo + batente do tamanco), `Lane/Annex` (anexo/WC + telhado + marcas),
  `Lane/Gate` (zona, parede, arte e porta), `Lane/Stairs` (arte, colisão e caminho do vizinho), `Lane/Balcony` (chão, arte, gancho e dica),
  `Lane/JoaoWindow` (inclui o parapeito), `Kitchen/Sink`, `Kitchen/Pot`, `Kitchen/PlateStack`, `Kitchen/KitchenWindow`, `FactoryRoof/RottenRoof`.
  Limites invisíveis ficam em `Bounds`; cenário de fundo em `Backdrop`; rua, lama e poças em `Lane/Street`; estendais da frente em `Lane/Foreground`.
- **Fachadas:** `Scenes/Level2/house_front.tscn` (script `HouseFront`) junta parede + telhado do kit. O telhado assenta sozinho: o fundo do beiral
  fica `eave_overlap` px abaixo do topo da parede, centrado (o contorno sólido das imagens é medido ao carregar; as imagens não são alteradas).
  Se um telhado precisar de um ajuste fino, usa `roof_nudge`. Toldos, placas e parapeitos são filhos da casa (mesma tela de 413 px, posição 0,0).
- **Sombras projetadas:** `DropShadow` (`Scripts/World/drop_shadow.gd`) é um `Sprite2D` filho do sprite que faz sombra: copia a textura do pai,
  pinta-a de preto com `opacity` e desloca-a `shadow_offset` px (luz de cima à esquerda), desenhada atrás do pai. Usada no anexo, tanque, portão,
  escadas, varanda, persianas, cesto, toldos, placa, parapeitos e no beiral de cada telhado.
- **Casa do Sr. João (exterior):** paredes do kit concatenadas, dois andares (`Lane/Backdrop/JoaoHouse/GroundFloor` e `UpperFloor`);
  no andar de cima o arco da wall_2 fica atrás do arco da varanda e a janela direita da wall_3 fica por baixo da persiana. O resto da varanda
  à direita do arco é `HouseFronts/Balconies/balcony.png` (`Lane/Balcony/RestArt`).
- **Profundidade:** a pintura do fundo está mais fria e com uma névoa por cima do horizonte (`FarLayer/Haze`); as fachadas e os estendais de trás
  estão ligeiramente esbatidos; `Lane/Backdrop/BaseShade` escurece onde as casas tocam na rua.

## Placeholders (por substituir)
- **Personagens:** a lavadeira e o vizinho não têm ciclo de andar (usam uma pose parada quando andam).
- **Adereços:** ganchos da corda (janela da mulher e varanda), resto da varanda à direita do arco,
  janela do quarto (vista de dentro), lava-loiça, panela, prateleira, pratos e janela da cozinha.
- **Cenário:** a cozinha ainda reutiliza o corredor escuro do nível 1; a casa da mulher é uma forma lisa; falta a fábrica (paredes/telhado).
- **Efeitos:** salpico de lama (código).
- **Áudio** (sintetizado, em `Assets/Audios/Placeholders/Level2/`): passos e salpico na lama, bater de asas, chaves, fechadura, portão, persiana, roldana, tosse, lavagem, arrulho partido, pratos, telhado a estalar. Faltam ainda o tema da cidade, o ambiente da ilha, as vozes e o murmúrio da multidão. Não há áudio na Drive.
