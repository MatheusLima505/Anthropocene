# Efeitos especiais das cartas

O sistema permite adicionar efeitos especiais a qualquer carta pelo Inspector, sem alterar o codigo de jogo e sem exigir que toda carta tenha um efeito. Cartas antigas sem efeitos continuam funcionando normalmente.

## Como adicionar um efeito a uma carta

1. Abra o arquivo `.tres` da carta no Godot.
2. No Inspector, encontre o grupo **Efeitos especiais**.
3. Aumente o tamanho do array e crie um recurso **SpecialEffectData** no novo elemento.
4. Configure o gatilho, o tipo, os valores e a descricao.
5. Repita o processo para adicionar mais de um efeito a mesma carta.

A descricao e exibida junto ao texto da carta, sob o titulo **Efeito especial**.

## Gatilhos

| Gatilho | Quando acontece |
| --- | --- |
| `WHEN_REVEALED` | Assim que a carta aparece. |
| `WHEN_ANY_CHOICE` | Quando o jogador escolhe qualquer um dos lados. |
| `WHEN_LEFT_CHOICE` | Somente quando o jogador escolhe o lado esquerdo. |
| `WHEN_RIGHT_CHOICE` | Somente quando o jogador escolhe o lado direito. |

## Tipos de efeito

| Tipo | Funcionamento |
| --- | --- |
| `STAT_DELTA` | Altera imediatamente uma das quatro estatisticas pelo valor informado. |
| `BONUS_NEXT_CHOICE` | Soma um bonus a variacao de uma estatistica na proxima escolha feita. |
| `MULTIPLY_NEXT_CHOICE` | Multiplica todas as variacoes da proxima escolha. |

### Campos

- **Stat:** Dinheiro, Meio Ambiente, Energia ou Satisfacao. Usado pelos efeitos que alteram uma estatistica.
- **Amount:** valor adicionado ou retirado. Exemplo: `0.10` aumenta em 10 pontos percentuais; `-0.05` reduz em 5 pontos percentuais.
- **Multiplier:** fator aplicado a todos os efeitos da proxima escolha. `2.0` dobra, `0.5` reduz pela metade, `0.0` anula e `-1.0` inverte os sinais.

## Regras importantes

- Efeitos imediatos ao revelar uma carta nao contam como um novo ano do reinado.
- Efeitos especiais acionados por uma escolha sao combinados com os efeitos normais dessa escolha antes da verificacao de fim de jogo.
- Modificadores de proxima escolha sao consumidos uma unica vez e podem acumular quando mais de um efeito os prepara.
- Os valores das estatisticas continuam limitados ao intervalo de 0 a 1.
- Reiniciar a partida limpa todos os modificadores pendentes.
- Se o array **Efeitos especiais** estiver vazio, a carta se comporta exatamente como antes.

Nenhuma carta foi criada ou alterada para usar esses efeitos nesta implementacao.
