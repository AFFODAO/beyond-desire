# Bairro da Enseada — plano de implantação

Manter o mapa de 1280 × 720, o centro da praça, a porta do café e os IDs de viagem. A casa e o café dão para um passeio contínuo no norte. O mercado e a floricultura compartilham um calçadão comercial que chega ao parque. A avenida norte–sul passa pela lateral da praça, sem atravessar a fonte. Um cruzamento liga o comércio à rua dos restaurantes; dessa rua parte uma viela residencial a leste.

| Setor | Percurso e uso do espaço |
| --- | --- |
| Casa e café | Entrada de jardim na casa; terraço pavimentado no café; atravessar a via em faixas junto à praça. |
| Praça e comércio | Fonte como referência, passeio contínuo até o parque e saída sinalizada para a praia. |
| Sul | Restaurante e fliperama em lotes separados. Casas de Yuna, Reina e Akira em lotes escalonados, com espaço lateral entre as fachadas. |
| Parque | Passeio que contorna o lago, recanto com bancos sob árvores, canteiros nas entradas. |
| Praia | Calçadão de acesso pelo sul, área de sombra a oeste, caminho até a margem e vegetação de restinga. |

Interiores usam a mesma escala do personagem. Na casa, separar quarto, banheiro, cozinha e sala com divisórias que tenham passagens. O café tem salão, confeitaria e balcão de serviço. No mercado, separar as gôndolas da fila do caixa; no restaurante, separar mesas e serviço. As casas das heroínas têm áreas de dormir e estar, com música, leitura e observação como referências próprias. Manter o eixo de chegada livre em todas as portas.

## Cenas para edição

| Elemento | Local de edição |
| --- | --- |
| Lotes e fachadas | `scenes/world/test_street.tscn` e `scenes/world/buildings/` |
| Pavimentação, praça e acessos | Camadas de tiles em `scenes/world/layers/town_terrain.tscn` |
| Parque, terraço e jardins | `street_gardens.tscn` e `garden_pond.tscn` em `scenes/world/layers/` |
| Praia e calçadão | `beach_environment.tscn` e `beach_walk.tscn` na mesma pasta |
| Dez interiores | `scenes/world/interiors/`. Os móveis, as divisórias, os pontos de interação e as posições das visitantes podem ser movidos no editor. |

## Comparação e validação

As capturas mostram as mesmas posições antes e depois da reforma. Foram registrados 14 enquadramentos comparáveis e uma imagem adicional do jardim carregado por saves antigos. A comparação reúne seis pares. [Comparação visual](world-review/comparison.png) · [Antes](world-review/before/) · [Depois](world-review/after/)

A revisão gráfica foi executada no Godot 4.7.2 com GL Compatibility em uma GeForce GTX 1050. O teste percorreu os mapas com a cápsula do jogador, verificou o acesso aos pontos de interação e simulou nove horários das três heroínas. Nos interiores, verificou as posições de visita, as colisões e o acesso até cada personagem. Yuna também foi observada saindo e retornando ao café com o avanço do relógio. [Teste de circulação](../tests/district_review.gd)

As dez portas passaram por duas viagens de ida e volta cada. Foram verificados o retorno da praia ao calçadão e o carregamento de posições antigas que agora coincidem com móveis ou fachadas. Os testes de persistência cobriram o estado das missões, inventário, relacionamentos e galeria. [Teste das portas](../tests/door_round_trip_tests.gd) · [Teste de persistência](../tests/gameplay_persistence_tests.gd)

Como acabamento, os quadros das famílias e as placas pequenas ainda usam arte compartilhada. A identificação de cada casa já vem da arquitetura, da planta e do mobiliário. [Origem da arte](district-art.md)
