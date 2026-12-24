# Swaying Waying — Guia para criadores de vias

[🌐 Idiomas](../../README.md) · [Guia do jogador](README.md) · [Guia para criadores de veículos](vehicles.md)

A qualidade da via altera a intensidade e o ritmo do balanço. A via funciona sem Swaying Waying. Não é necessário importar nada nem declarar dependências.

## Categorias de via

Adicione uma categoria à lista `categories` no nível superior do arquivo `.street.lua`. Mantenha as entradas existentes.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Categoria | Efeito |
| --- | --- |
| `swaying_waying_rough` | Fixe o fator em 1,25. |
| `swaying_waying_smooth` | Fixe o fator em 0,7. |
| `swaying_waying_rougher` | Multiplique o fator automático por 1,25. |
| `swaying_waying_smoother` | Multiplique o fator automático por 0,7. |

Valores fixos têm prioridade. Dois valores fixos geram um aviso e restauram o fator automático. Sem valor fixo, multiplicadores conflitantes têm o mesmo efeito.

## Resposta automática

Com influência da via de 100%, vias sem etiquetas usam estes valores. O mod interpola os valores entre os limites de velocidade.

| Limite (km/h) | Fator | Onda curta | Onda longa | Terceira onda |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1,25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0,7× | 36% | 44% | 20% |

**Influência da via** ajusta as diferenças em relação à resposta a 160 km/h, incluindo os efeitos das categorias. A opção **Desativado** usa essa resposta em todas as vias. Acima de 100%, as diferenças aumentam. O fator combinado da via e do veículo permanece entre 0,35 e 2.

O mod suaviza as mudanças ao longo do trajeto sem reiniciar as fases das ondas. A inclinação nas curvas depende separadamente da velocidade e da curvatura.

## Pontes e túneis

O veículo memoriza a última via comum. As etiquetas da estrutura substituem as da linha e usam o fator de velocidade original. Sem histórico, o mod verifica os dois sentidos e prefere o maior limite. Se a busca falhar, tenta novamente após 100 m e continua verificando a via atual.

## Testar a via

1. Compare trechos com e sem etiquetas com a mesma velocidade e o mesmo limite.
2. Defina **Influência da via** como 100%. Recarregue o jogo salvo.
3. Cruze o limite do trecho nos dois sentidos. Verifique a entrada de um túnel ou de uma ponte.
4. Repita com a influência da via desligada. A diferença deve desaparecer.

<!-- en: 58ad4b4ef462efea06a1476b0ac24d2c059b42f75765317bcd409ae74a5b8766 -->
