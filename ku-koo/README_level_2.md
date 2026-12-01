# Nível 2 · a ilha

Cena: `Scenes/Level2/level_2_ilha.tscn` (script `Scripts/Level2/level_2_ilha.gd`, que estende `LevelFlow`).
O nível 1 carrega este nível quando acaba (`next_level`).

## Resolução
O viewport base passou a 1920x1080 (stretch `canvas_items`, aspect `expand`).
O zoom das câmaras subiu ×5/3, por isso o mundo continua enquadrado como antes.
O HUD e as legendas também foram escalados ×5/3.

## Sequência
1. O pombo cai na lama, tenta voar duas vezes e falha, e olha para as asas.
2. A mulher demonstra a corda da persiana a ser presa no gancho.
3. No portão, o vizinho procura as chaves: "Onde é que eu pus as chaves?".
4. Empurra o tamanco até ao tanque, sobe ao telhado do anexo e leva as chaves ao vizinho, que abre o portão e sobe as escadas.
5. Na varanda, puxa a corda da persiana do Sr. João. Ao largar, ele grita "Xô!". Depois de 2 quedas aparece a dica do gancho.
6. Quando a persiana fica presa, o pombo entra no quarto e ouve a conversa com o Sr. João.
7. Na cozinha, sobe pelo lava-loiça, pela panela e pelos pratos (que abanam e deitam o pombo abaixo se ficar parado), e empurra a janela.
8. No telhado da fábrica, o telhado cede, o ecrã faz fade e aparece o cartão de fim.

## Placeholders (por substituir)
- **Personagens:** Sr. João, mulher do tanque, vizinho, transeuntes (homem/mulher). Falta também a animação do pombo a olhar para as asas.
- **Adereços:** tamanco, chaves, tanque, anexo, portão, escadas, varanda, janelas (escura/acesa), roldana, cama, frascos de remédio, jornal, lava-loiça, panela, pratos, janela da cozinha.
  Estão em `Assets/Sprites/Level2/Placeholders/`.
- **Cenário:** fachadas da ilha e camada de fundo (Clérigos, telhados, fumo), desenhadas por código em `ilha_backdrop.gd` / `ilha_far_layer.gd`. O quarto e a cozinha do Sr. João reutilizam os corredores do nível 1, em tons de cinzento. Falta também o telhado da fábrica.
- **Efeitos:** salpico de lama, brilho das chaves, marcas de orientação, colapso do telhado (feitos em código).
- **Áudio** (sintetizado, em `Assets/Audios/Placeholders/Level2/`): passos e salpico na lama, bater de asas, chaves, fechadura, portão, persiana, roldana, tosse, lavagem, arrulho partido, pratos, telhado a estalar. Faltam ainda o tema da cidade, o ambiente da ilha, as vozes e o murmúrio da multidão.
