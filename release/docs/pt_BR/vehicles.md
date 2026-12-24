# Swaying Waying — Guia para criadores de veículos

[🌐 Idiomas](../../README.md) · [Guia do jogador](README.md) · [Guia para criadores de vias](tracks.md)

A maioria dos veículos funciona automaticamente. Mantenha os metadados e o transformador original. O modelo não precisa declarar Swaying Waying como dependência. Adicione os campos dos exemplos às tabelas existentes.

## Etiquetas de recursos

Adicione as etiquetas a `metadata.transportVehicle.filterTags` no arquivo `.mdl`. Mantenha as etiquetas existentes.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Etiqueta | Efeito |
| --- | --- |
| `swaying_waying_none` | Deixe todo o modelo inalterado. Esta etiqueta tem prioridade. |
| `swaying_waying_only_camera` | Mantenha o movimento original. Ignore as opções de balanço e permita apenas câmeras estáveis. |
| `swaying_waying_no_camera` | Permita o balanço sem adicionar câmeras ou rótulos de câmera. |

Combinar as duas últimas etiquetas desativa os dois recursos. As configurações do jogador continuam valendo. Se apenas câmeras forem permitidas, **Estável** e **Ambas** e suas variantes extras permitem vistas estáveis. As câmeras existentes permanecem.

## Resposta do veículo

Combine uma etiqueta de intensidade com uma de perfil. Se houver conflito em um dos pares, o mod emite um aviso e ignora esse par.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Etiqueta de intensidade | Multiplicador |
| --- | --- |
| `swaying_waying_rougher` | 1,25× |
| `swaying_waying_smoother` | 0,7× |

| Etiqueta de perfil | Início do aumento (km/h) | Intensidade máxima (km/h) | Onda curta (m) | Terceira onda (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Padrão | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

Com **Ativado**, a intensidade fica em 5% de 5 km/h até a velocidade inicial do perfil. Depois sobe até o máximo. A opção **Oscilação independente da velocidade** pula esse aumento. A onda longa mede 65 m em todos os perfis.

Com variação normal, os valores 0, 0,5 e 1 de `metadata.transportVehicle.comfortFactor` resultam nos fatores 1,1, 1 e 0,9, respectivamente. Só contam as entradas de carga que incluem `PASSENGERS` de forma explícita. Valores ausentes, automáticos (−1) ou inválidos resultam em 1. As datas de disponibilidade não têm efeito.

O fator de manutenção varia de 0,95 no melhor estado a 1,1 no pior. O mod ajusta a diferença entre cada fator automático e 1 antes de multiplicar os fatores. As etiquetas de intensidade têm sempre efeito integral.

| Variação dos veículos | Escala |
| --- | --- |
| Desativado | 0% |
| Reduzida | 50% |
| Normal | 100% |
| Aumentada | 150% |
| Forte | 200% |

## Selecionar uma carroceria

Adicione `swayingWaying` a `metadata`. Defina `group` com o nome de um nó. O nome deve aparecer exatamente uma vez em cada nível de detalhe (LOD) ativo.

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Só se movem os grupos indicados e seus descendentes aptos. Se uma seção obrigatória falhar em qualquer LOD ativo, todo o modelo fica inalterado.

## Veículos articulados e tênderes

Defina uma seção para cada carroceria independente.

```lua
swayingWaying = {
    skipFromLod = 2,
    wheelbase = 12.0,
    sections = {
        { group = "engine_body", lag = 0.0 },
        { group = "tender_body", lag = 8.0, wheelbase = 8.0 },
    },
},
```

- Use de 1 a 32 entradas consecutivas a partir de 1. Não aninhe seções nem compartilhe nomes ou apelidos.
- O campo obrigatório `lag` indica uma distância finita de pelo menos 0 m. Use 0 na frente. Um atraso de 8 m usa o movimento 8 m atrás. A onda longa considera a orientação. As seções compartilham a inclinação nas curvas.
- Use `wheelbase` para a distância entre os apoios (2–30 m). Esse valor opcional afeta a arfagem e o movimento vertical. O valor da seção tem prioridade sobre o do modelo. Na falta deles, o mod usa as posições dos truques virtuais, depois 65% do comprimento do modelo dentro dos limites e por fim 10 m.

Seções automáticas exigem grupos de carroceria consistentes entre LODs ativos. Cada grupo precisa de pelo menos dois apoios. A distância entre os apoios extremos deve ser de 2 a 30 m. Os pontos médios dos vãos adjacentes devem ficar a pelo menos 2 m entre si. Caso contrário, grupos adequados podem compartilhar o balanço.

## Nomes por LOD

Quando os nomes variarem, use um mapa `groupsByLod` não vazio. Indique apenas LODs existentes. O primeiro é 0.

```lua
swayingWaying = {
    skipFromLod = 2,
    sections = {
        {
            group = "body",
            lag = 0.0,
            groupsByLod = {
                [0] = "body_high",
                [1] = "body_medium",
                [2] = "body_low",
            },
        },
    },
},
```

Os LODs omitidos usam `group`. Com um mapa completo, esse valor pode ser um nome lógico. Inclua LODs inativos se os acessórios precisarem de pontos de fixação sem animação.

## Pivô e eixos

O pivô padrão usa X e Y do grupo nas coordenadas do modelo. Os limites do modelo determinam Z. Para mudar o pivô, forneça três coordenadas finitas em metros a partir da origem do modelo. O mesmo pivô vale para todos os LODs.

```lua
swayingWaying = {
    sections = {
        {
            group = "offset_body",
            lag = 0.0,
            pivot = { x = 4.0, y = 0.0, z = 0.8 },
        },
    },
},
```

Com `axes = "model"`, X acompanha o comprimento do veículo, Y a largura e Z aponta para cima. O mod compensa rotação, reflexão e escala. Para usar a orientação local, escolha `axes = "group"` com eixos ortogonais. O pivô continua nas coordenadas do modelo. As transformações devem ser afins e invertíveis.

## Peças fixas

Selecione `body`. Coloque os mecanismos fixos fora desse grupo. Ramos com eixos listados em `metadata.railVehicle.config.axles` ficam fixos.

```text
RootNode
  body
    body_mesh
    windows
    doors
  bogie_front
  bogie_rear
  fixed_mechanism
```

Os demais filhos herdam o movimento. Se o nó pai também incluir os eixos, selecione a carroceria diretamente. Um localizador vazio com nome pode se mover se não tiver filhos nem animações.

Para detecção automática, coloque a carroceria basculante no mesmo nível dos truques. Ligue a geometria rígida e as skins dos acessórios diretamente à carroceria. Cada skin precisa de um osso animado. Use apenas ossos terminais sem malha ou posicionamento separado. Deixe as passagens entre carros fora do grupo. Engates adjacentes se movem de forma independente.

## Alcance do balanço

`skipFromLod` indica o primeiro LOD sem balanço. Use um valor de 1 ao total de LODs, com ou sem seções. O valor 2 inclui os LODs 0 e 1. O mod mantém alcances maiores de callbacks. Antes de ampliar o alcance de um transformador personalizado, verifique cada LOD adicional.

A seleção automática usa o limite `visibleTo` mais próximo de 500 m entre os de pelo menos 350 m. Em caso de empate, escolhe a menor distância. Se todos os limites forem inferiores a 350 m, todos os LODs são elegíveis. Se faltarem distâncias ou forem inválidas, vale a contagem de LODs. A seleção respeita limites personalizados.

Para passagens entre carros com skin, o mod pode descartar os últimos LODs sem eixos. Os demais devem ter a mesma carroceria e as mesmas quantidades de truques e eixos. Limites explícitos são obrigatórios. As distâncias de visibilidade nunca mudam.

## Transformadores personalizados e acessórios

Use referências por nome. Novos pivôs podem invalidar índices armazenados. O mod encaminha os callbacks de atualização, emissão de partículas e geração de modelos com seus parâmetros. Se não encontrar um callback, não adapta o modelo.

O mod preserva suspensões conhecidas presentes em todos os LODs ativos. O USRA usa `sway` e `tender_sway` com `::/vehicle/shared/ani/tilt.ani`. O AM415 usa `am_lift`, `am_pitch` e `am_roll` com os arquivos `ani/am_*.ani` correspondentes. Para permitir câmeras, use a etiqueta exclusiva de câmeras.

Valores numéricos em `seatProvider.seats[].group`, `particleSystem.emitters[].child` e `cameraConfig.positions[].group` contam os nós em pré-ordem a partir da raiz original do LOD 0, com índice 0. Cada destino precisa de um nome exclusivo. Os números em `cargoEntry.seats` indicam posições na lista de assentos a partir de 0. Não deixe lacunas.

Use o mesmo nome de âncora da câmera em todos os LODs. Para compartilhar uma âncora entre variantes da malha da carroceria, use referenciais rígidos idênticos sem posicionamento separado, animação ou conflito de nomes.

Para carrocerias geradas, forneça em cada entrada de `metadata.transformatorConfig.params.randomGroups` listas contínuas de nomes de recursos em `models` e de nós pais em `locators`. Uma lista de modelos não vazia conta como conteúdo da carroceria. Só essas referências a localizadores acompanham automaticamente os acessórios móveis.

## Erros de configuração

Procure o modelo e o campo em `stdout.txt`. Campos desconhecidos e valores inválidos impedem a adaptação. Reserve `metadata.transformatorConfig.params.swayingWaying` para o mod.

| Texto do registro | Ação |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Defina o atraso da segunda seção. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Confira a grafia e o uso de maiúsculas no segundo LOD. |
| `has no movable body content` | Verifique os ramos com eixos fixos. |

## Verificar um modelo

Execute os comandos no [repositório do código-fonte](https://github.com/APasz/transportfever3-swaying-waying) com Python 3.10 ou posterior e Lua 5.2 ou posterior. Recursos tipados exigem `tl`. O pacote do jogo não inclui o verificador.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Omita o alvo para verificar os modelos do jogo base. Uma pasta de mod precisa de `mod.json`.
- Para um arquivo isolado, use `--namespace` se necessário. Repita `--dependency` para outros fornecedores de recursos.
- Selecione o jogo com `--game-dir` ou `TPF3_GAME_DIR`. Use `--verbose` para ver detalhes por LOD.

A verificação falha por erros de carregamento, mudanças na geometria ou nos materiais em repouso ou ausência de modelos ferroviários. A opção `--strict` também rejeita avisos e modelos ferroviários ignorados. Exclusões explícitas, modelos exclusivos para câmeras e suspensões conhecidas passam na verificação. O verificador não gera câmeras.

Teste os dois sentidos e as mudanças de LOD no jogo. Confira rodas, articulações, portas, assentos, rótulos, partículas e câmeras com os mods previstos.

<!-- en: d807df74f15dfb9e46923de89d2d02f7156328a0db9abff9b8e3a2fe0d27028a -->
