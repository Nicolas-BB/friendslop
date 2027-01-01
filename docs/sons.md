# Sons

De onde vem cada som do jogo. Todos são do [Freesound](https://freesound.org) e têm a licença **CC0**: o autor liberou o uso sem pedir nada em troca. Mesmo assim, os nomes ficam aqui, como agradecimento.

Os arquivos estão em `game/sound/files/`. Cada um veio da prévia pública do site e foi convertido para `.ogg`, em um canal só (mono), com o pico em −1 dB e sem o silêncio do começo.

| Som | Arquivo | Freesound | Autor | Licença |
|---|---|---|---|---|
| Passo | `step.ogg` | [Cloth_And_Shoes_On_Concrete_22](https://freesound.org/s/778502/) | BlondPanda | CC0 |
| Pulo | `jump.ogg` | [Cute Bounce Jump.wav](https://freesound.org/s/618961/) | Hemplock | CC0 |
| Cair em pé | `land.ogg` | [Landing_Stone_1.wav](https://freesound.org/s/422753/) | KieranKeegan | CC0 |
| Tombo | `fall.ogg` | [Body Fall Over.wav](https://freesound.org/s/82027/) | raubana | CC0 |
| Esbarrão | `bump.ogg` | [Punch Land Soft](https://freesound.org/s/686321/) | CJspellsfish | CC0 |
| Madeira | `wood.ogg` | [Wood block hit](https://freesound.org/s/218460/) | thomasjaunism | CC0 |
| Plástico | `plastic.ogg` | [Cup Drop](https://freesound.org/s/150501/) | davdud101 | CC0 |
| Metal | `metal.ogg` | [Empty can falling](https://freesound.org/s/455130/) | Rvgerxini | CC0 |
| Louça | `ceramic.ogg` | [Ceramic Cup Hit.wav](https://freesound.org/s/615308/) | johnnydekk | CC0 |
| Bola | `ball.ogg` | [BasketballBounce.wav](https://freesound.org/s/505628/) | Blankened | CC0 |
| Pato | `duck.ogg` | [Squeaky Toy Sound Effect](https://freesound.org/s/686447/) | donblaxter | CC0 |
| Arremesso | `throw.ogg` | [Whoosh #1](https://freesound.org/s/427823/) | Kinoton | CC0 |
| Beber | `drink.ogg` | [Drink / Drinking liquid](https://freesound.org/s/445970/) | Breviceps | CC0 |
| Bipe da filmadora | `beep.ogg` | [DSLR Beep](https://freesound.org/s/740670/) | qubodup | CC0 |
| Partida do carro | `car_start.ogg` | [Car_StartDriveAway.aif](https://freesound.org/s/119829/) | kbnevel | CC0 |
| Motor do carro | `car_engine.ogg` | [Sedan engine loop](https://freesound.org/s/748027/) | Dmitry_mansurev64 | CC0 |
| Freio de mão | `handbrake.ogg` | [Handbrake.wav](https://freesound.org/s/173007/) | ninebilly | CC0 |
| Derrapagem | `skid.ogg` | [tire_skid_02](https://freesound.org/s/774265/) | loganzsound | CC0 |

A partida junta dois pedaços do original, a chave girando e a arrancada, sem a espera entre eles. O motor repete um trecho de 8 segundos, com o fim emendado no começo, e fica mais agudo quanto mais rápido o carro anda. Os quatro sons do carro só tocam na viagem, em `game/menu/trip_stage.tscn`.

## Um objeto novo

O som da batida depende do material, escrito no próprio objeto, no metadado `sound`: `WOOD`, `PLASTIC`, `METAL`, `CERAMIC`, `BALL` ou `DUCK`. Sem ele, o objeto soa como plástico.
