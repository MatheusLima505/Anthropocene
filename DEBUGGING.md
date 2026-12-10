# Ferramentas de debug

O painel de debug é criado automaticamente quando o jogo roda em uma build de debug (por exemplo, pelo botão **Run** do editor Godot). Ele não é criado em builds de produção. A opção `debug_tools_enabled` no nó raiz da `GameScene` também permite desativá-lo durante o desenvolvimento.

## Atalhos

| Tecla | Ação |
|---|---|
| F3 | Abrir/fechar o painel |
| F4 | Aplicar a escolha da esquerda da carta atual |
| F5 | Aplicar a escolha da direita da carta atual |
| F6 | Reiniciar a partida |

## O que o painel mostra

- FPS e memória estática utilizada pelo jogo.
- Ano do mandato, cartas utilizadas e cartas restantes.
- Personagem/carta atual, caminho do arquivo `.tres` e rótulos das duas escolhas.
- Valor percentual dos quatro atributos.

## Controles de teste

- **Escolher esquerda/direita:** simula o swipe correspondente e percorre o mesmo fluxo normal de escolha e animação.
- **Reiniciar partida:** reinicia atributos, ano e baralho.
- **-10% / +10%:** altera o atributo selecionado em 0,1. Os limites continuam sendo 0 e 1; alcançar um limite aciona o game over normalmente.
- **Eventos recentes:** registra carregamento de cartas, escolhas e seus efeitos, ajustes, reinício e game over. Os mesmos eventos aparecem no painel Output do editor com o prefixo `[DEBUG]`.

As escolhas por atalho e pelos botões são ignoradas enquanto a carta estiver animando, sendo arrastada ou quando a partida já terminou.

## Onde ver erros

Durante a execução pelo editor, consulte as abas **Debugger** e **Output**. O painel do jogo complementa esses recursos com o estado atual e os últimos eventos; ele não substitui a pilha de chamadas nem os erros do depurador do Godot.
