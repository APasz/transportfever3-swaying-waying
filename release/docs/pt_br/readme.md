# Swaying Waying — Guia do jogador

[🌐 Idiomas](../../readme.md) · [Guia para criadores de veículos](vehicles.md) · [Guia para criadores de vias](tracks.md)

O mod adiciona balanço, inclinação para fora das curvas e câmeras opcionais a trens, carros de passageiros, vagões e bondes. Os efeitos são visuais e não alteram o desempenho dos veículos. Ative o mod ao iniciar uma partida ou carregar um jogo salvo. **Recarregue o jogo salvo depois de alterar uma configuração.**

## Configurações

| Configuração | Padrão | Efeito |
| --- | --- | --- |
| Modo de balanço | Ativado | A opção **Desativado** interrompe o balanço e a inclinação nas curvas. |
| Câmeras a bordo | Desativadas | Escolha uma vista para cada veículo compatível. |
| Intensidade do balanço | 1× | Ajuste os três eixos juntos (de 0,25× a 2×). |
| Proporção da rolagem | 1× | Balanço lateral (de desligado a 2×). |
| Proporção da arfagem | 1× | A frente e a traseira sobem e descem em sentidos opostos (de desligado a 2×). |
| Proporção vertical | 1× | Movimento vertical de toda a carroceria (de desligado a 2×). |
| Intensidade da inclinação em curvas | 1× | Inclinação para fora da curva, independente do balanço (de desligado a 2×). |
| Balanço em reta / curva | 100 / 100 | Porcentagem do balanço nas retas e nas curvas. |
| Intervalo de amostragem de curvas | 1 m | Distância entre medições da curvatura. |
| Influência da via | 100% | Efeito da qualidade da via na intensidade e no ritmo (de desligado a 150%). |
| Intervalo de amostragem da via | 5 m | Distância entre verificações da qualidade da via. |
| Variação dos veículos | Normal | Efeito do conforto e da manutenção. |
| Registro detalhado de modelos | Desativado | Registre as peças móveis de cada nível de detalhe (LOD). |
| Uso de memória | Padrão | Número de veículos cujo histórico de movimento será mantido. |

Abaixo de 5 km/h em qualquer sentido, o balanço e a inclinação param gradualmente. A opção **Ativado** começa com 5% a 5 km/h. O perfil padrão atinge a intensidade máxima a 120 km/h. Com **Oscilação independente da velocidade**, a intensidade desejada é a máxima a partir de 5 km/h. O balanço ainda acompanha a distância percorrida e a inclinação depende da velocidade.

A proporção de cada eixo multiplica o valor de **Intensidade do balanço**. Para usar só a inclinação nas curvas, mantenha **Modo de balanço** ligado e desligue os três eixos.

**100 / 0** mantém todo o balanço nas retas e o elimina nas curvas de raio até 1.000 m. **0 / 100** inverte o efeito. Curvas suaves usam valores intermediários. A média da curvatura abrange 40 m à frente e 40 m atrás. Curvas opostas podem se anular. Sem dados de curvatura, o balanço é normal e não há inclinação.

Intervalos curtos acompanham melhor as mudanças. Intervalos longos reduzem o uso da CPU, mas podem causar saltos visíveis. Os dois controles oferecem A cada quadro / 1 m / 3 m / 5 m / 10 m / 15 m.

Por padrão, uma via de 160 km/h produz balanço normal. O limite de 100 km/h aumenta a intensidade em 25% e o de 350 km/h a reduz em 30%. Desligue **Variação dos veículos** para eliminar os efeitos do conforto dos passageiros e da manutenção. As etiquetas dos veículos continuam valendo.

## Câmeras a bordo

| Modo | Vistas disponíveis |
| --- | --- |
| Desativadas | Mantenha apenas as câmeras existentes. |
| Estável | Acompanhe o veículo sem o balanço adicional. Rampas e a inclinação original ainda podem afetar a vista. |
| Oscilante | Acompanhe a carroceria em movimento. Requer balanço. |
| Ambas | Compare as duas vistas na mesma posição em repouso. Sem balanço, só a vista estável fica disponível. |

O mod mantém as câmeras existentes e reutiliza vistas equivalentes. Escolhe um assento da tripulação ou, se necessário, uma câmera existente.

Modos extras como **Ambas + Extras** tentam, em ordem, um assento da tripulação, um de passageiro, uma câmera existente e uma vista externa. A câmera externa fica perto da traseira, 0,5 m acima do veículo e da carga, voltada para a frente. O mod ignora posições inseguras.

## Compatibilidade

- **Cayde's Track Cant** é incompatível. Desative um dos mods.
- Em **James' Reusable US Assets**, desligue **Enable Railcar Swaying** para evitar balanço duplo.
- Real Track Cant, Realistic Environment Pro e Auto Passenger Cameras são opcionais. A ordem de carregamento é livre. Outros mods podem substituir a lista de câmeras.

## Solução de problemas

- O balanço pode parar nos LODs distantes. As opções gráficas afetam a distância de troca. O criador também pode desativar o movimento ou as câmeras.
- Para vagões sem cabine, tente **Ambas + Extras**.
- Se o registro indicar um limite de histórico, aumente **Uso de memória** se possível.

Ative **Registro detalhado de modelos**. Recarregue o jogo salvo. Procure em `stdout.txt` o caminho do arquivo `.mdl`. Antes de reiniciar, copie o registro da pasta `crash_dump` nos dados de usuário do jogo. Após uma falha, use a cópia com data e hora. Inclua o veículo, as configurações, os passos para reproduzir o problema e o registro no relatório.

<!-- en: 53f9a3327f4f27d9f0ef6c25cab1f748eeb7c712b222b92a7ed69305053756ec -->
