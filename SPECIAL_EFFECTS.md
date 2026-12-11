# Efeitos especiais das cartas

O sistema permite adicionar efeitos especiais a qualquer carta pelo Inspector, sem alterar o codigo de jogo e sem exigir que toda carta tenha um efeito. Cartas antigas sem efeitos continuam funcionando normalmente.

## Como adicionar um efeito a uma carta

1. Abra o arquivo `.tres` da carta no Godot.
2. No Inspector, encontre o grupo **Efeitos especiais**.
3. Aumente o tamanho do array e crie um recurso **SpecialEffectData** no novo elemento.
4. Configure o gatilho, o tipo, os valores e a descricao.
5. Repita o processo para adicionar mais de um efeito a mesma carta.

A descricao aparece em uma caixa separada, intitulada **Efeito adicional**, abaixo do texto narrativo da carta. A caixa so aparece quando existe pelo menos uma descricao preenchida. Os campos e as opcoes do Inspector aparecem em portugues.

## Gatilhos

| Opcao no Inspector | Quando acontece |
| --- | --- |
| Ao aparecer | Assim que a carta aparece. |
| Ao escolher qualquer lado | Quando o jogador escolhe qualquer um dos lados. |
| Ao escolher esquerda | Somente quando o jogador escolhe o lado esquerdo. |
| Ao escolher direita | Somente quando o jogador escolhe o lado direito. |

## Tipos de efeito

| Opcao no Inspector | Funcionamento |
| --- | --- |
| Alterar atributo imediatamente | Altera uma das quatro estatisticas no gatilho escolhido. |
| Adicionar bonus a proxima escolha | Soma um bonus a variacao de uma estatistica na proxima escolha feita. |
| Multiplicar proxima escolha | Multiplica todas as variacoes da proxima escolha.

### Campos

- **Atributo:** Dinheiro, Meio ambiente, Energia ou Satisfacao. Usado pelos efeitos que alteram uma estatistica.
- **Valor:** quantia adicionada ou retirada. Exemplo: `0.10` aumenta em 10 pontos percentuais; `-0.05` reduz em 5 pontos percentuais.
- **Multiplicador:** fator aplicado a todos os efeitos da proxima escolha. `2.0` dobra, `0.5` reduz pela metade, `0.0` anula e `-1.0` inverte os sinais.
- **Descricao:** texto que aparece na carta para explicar ao jogador o que o efeito faz.

## Efeitos especiais de cada decisao

Alem dos efeitos gerais da carta, cada escolha (esquerda ou direita) pode ter sua propria lista de efeitos.

1. Abra a carta `.tres` no Godot.
2. Expanda a escolha **left** ou **right** na secao **Escolhas**.
3. Dentro do recurso da escolha, encontre **Efeitos especiais da decisao**.
4. Aumente o tamanho da lista e crie um recurso **DecisionEffectData** para cada efeito.
5. Configure tipo, descricao, atributo e valor.

Esses efeitos so sao executados quando aquela decisao especifica e escolhida. Enquanto o jogador arrasta a carta para um dos lados, a caixa **Efeito adicional** mostra a descricao dos efeitos daquela decisao. Ao voltar a carta para o centro, a explicacao da decisao desaparece.

Os tres tipos disponiveis sao os mesmos do sistema geral:

- **Alterar atributo imediatamente:** soma ou subtrai o valor escolhido durante a decisao atual.
- **Adicionar bonus a proxima escolha:** prepara um bonus em um atributo para a proxima decisao feita.
- **Multiplicar proxima escolha:** multiplica todos os efeitos base da proxima decisao feita.

Os efeitos imediatos de uma decisao sao somados aos efeitos normais daquele lado e aplicados juntos. Bonus e multiplicadores configurados na decisao nao alteram a decisao atual: ficam preparados para a proxima. Eles podem acumular com modificadores pendentes de outras cartas.

A previa dos indicadores nas barras tambem considera os efeitos imediatos da decisao selecionada e os modificadores pendentes, sem consumi-los antes da escolha.

## Regras importantes

- Efeitos imediatos ao revelar uma carta nao contam como um novo ano do reinado.
- Efeitos especiais acionados por uma escolha sao combinados com os efeitos normais dessa escolha antes da verificacao de fim de jogo.
- Modificadores de proxima escolha sao consumidos uma unica vez e podem acumular quando mais de um efeito os prepara.
- Os valores das estatisticas continuam limitados ao intervalo de 0 a 1.
- Reiniciar a partida limpa todos os modificadores pendentes.
- Se o array **Efeitos especiais** estiver vazio, a carta se comporta exatamente como antes.

Nenhuma carta foi criada ou alterada para usar esses efeitos nesta implementacao.
