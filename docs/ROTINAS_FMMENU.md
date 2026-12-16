# Rotinas do `fmMenu` (`TfmIndex`)

O `fmMenu.pas` é a janela principal e concentra a maior parte da lógica vinda do
Delphi: 788 rotinas com corpo. Aqui elas estão por assunto; a visão geral e as
demais units estão em [ARQUITETURA_E_ROTINAS.md](ARQUITETURA_E_ROTINAS.md).

Colunas: `D` existe no fonte oficial (`39213cc`) com o mesmo nome e `P` só
existe no port. `Controle.OnClick` é um evento ligado no `.lfm`. "Sem uso atual"
marca rotina que nada chama hoje. A legenda do botão na tela
aparece entre aspas.

## Sumário

- [Janela, ribbon, abas e menu do programa](#janela-ribbon-abas-e-menu-do-programa) (129)
- [Músicas, hinários, busca e coletâneas](#músicas-hinários-busca-e-coletâneas) (130)
- [Projeção, slides e monitores](#projeção-slides-e-monitores) (51)
- [Player e áudio](#player-e-áudio) (20)
- [Vídeos on-line e grade de vídeos](#vídeos-on-line-e-grade-de-vídeos) (46)
- [Bíblia e Busca Bíblica](#bíblia-e-busca-bíblica) (63)
- [Liturgia e guia Avulsa](#liturgia-e-guia-avulsa) (78)
- [Itens Agendados](#itens-agendados) (21)
- [Texto Interativo, Anotações e Painel Dinâmico](#texto-interativo-anotações-e-painel-dinâmico) (38)
- [Sorteio](#sorteio) (22)
- [Cronômetro, Crono Culto e Relógio](#cronômetro-crono-culto-e-relógio) (34)
- [Aparência, tema e layout](#aparência-tema-e-layout) (67)
- [Configuração, arquivos, rede e sistema](#configuração-arquivos-rede-e-sistema) (49)
- [Substitutos da WinAPI](#substitutos-da-winapi) (12)
- [Modo desenvolvedor](#modo-desenvolvedor) (24)

Classes da unit:

| Classe | Papel |
|---|---|
| `TfmIndex` | a janela principal |
| `TfmColorButton` | botão de escolha de cor, no lugar do `TbsSkinColorButton` |
| `TCardAlbum` | cartão de álbum da tela de coletâneas |
| `TBotaoJanela` | minimizar, maximizar e fechar da barra de título própria |
| `TArestaResize` | aresta invisível que redimensiona a janela |
| `TFileNameEdit` | campo de arquivo com o seletor do programa |
| `TAcessoTexto` | acesso a propriedades protegidas do `TControl` |

## Janela, ribbon, abas e menu do programa

A janela não tem borda do sistema: barra de título, arestas, abas e menu são do programa.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AbaConteudoLargura` | P | Largura da aba, com ícone e botão de fechar. | `AbaConteudoPaint`, `AbaConteudoNoPonto` |
| `AbaConteudoMouseDown` | P | Abre a aba clicada ou marca o "x" apertado; o fechamento ocorre ao soltar. | `CriaAbasConteudo` |
| `AbaConteudoMouseLeave` | P | Repassa para `RealcaAbaConteudo(nil, False)`. | `CriaAbasConteudo` |
| `AbaConteudoMouseMove` | P | Atualiza o realce das abas de conteúdo. | `CriaAbasConteudo` |
| `AbaConteudoMouseUp` | P | Fecha a aba ao soltar sobre o "x"; arrastar para fora desiste. | `CriaAbasConteudo` |
| `AbaConteudoNoPonto` | P | Aba de conteúdo sob o mouse, indicando se é no "x". | `AbaConteudoMouseDown`, `AbaConteudoMouseMove`, `AbaConteudoMouseUp` |
| `AbaConteudoPaint` | P | Desenha abas, ícone, texto e "x", com o realce; a ativa na cor do conteúdo (na Busca Bíblica, na cor da faixa, como no Delphi). | `CriaAbasConteudo` |
| `AbaLinhasShow` | P | Agenda o ajuste ao mostrar a aba, porque campos ocultos só ganham altura depois. | `RegistraLinhas` |
| `abrePagina` | D | Torna a aba visível e a ativa, incluindo-a no menu de abas abertas; ponto único de abertura de páginas. | `LouvorJA.OnTabTimer`, `dmComponentes.tmrCronoTimer`, `fmIniciando.Arranca`, `ogFavoritosItemClick` e mais 26 |
| `AjustaPaginaSobre` | P | Monta as duas colunas da página Sobre. | `FormCreate`, `bsAppMenu1Items1Click` |
| `AlinhaAtalhosRibbon` | P | Atalhos (Busca Rápida, Abas, Favoritos, contato, menu, ajuda) presos à borda direita. | `AplicaTemaJanela`, `CriaAbasRibbon` |
| `AplicaCorAppMenuItem` | P | Cor do item: normal, ativo ou comando. | `SelecionaAppMenuItem`, `AplicaTema` |
| `AplicaGeometria` | P | Força a geometria mesmo que o LCL ache que já está nela. | `AplicaMaximizeFrameless`, `GaranteMaximizada`, `GaranteJanelaVisivel`, `TimerJanelaTimer` |
| `AplicaIconeJanela` | P | Põe o ícone do programa na janela e na barra de tarefas. | `fmIniciando.Arranca`, `verVersao`, `fmMusica.AplicaIconeJanela` |
| `AplicaMaximizeFrameless` | P | Maximiza/restaura por `SetBounds` na área útil do monitor e guarda o tamanho anterior. | `btwsMaximizedClick` |
| `AplicaTemaJanela` | P | Aplica as cores do tema ao ribbon e à barra de status. | `AplicaTema` |
| `ApplicationActivate` | D | O programa ganhou o foco: reativa os botões da barra de título. | `FormCreate` |
| `ApplicationDeactivate` | D | O programa perdeu o foco: esmaece os botões da barra de título. | `FormCreate` |
| `AtualizaArestasRedimensionamento` | P | Reposiciona as arestas, as traz para o topo dos irmãos no Qt e as esconde com a janela maximizada. | `CriaArestasRedimensionamento`, `AplicaMaximizeFrameless`, `GaranteMaximizada`, `FormResize`, `abrePagina` |
| `botoesFavoritos` | D | Habilita Adicionar ou Remover dos favoritos conforme a página. | `ogFavoritosItemClick`, `marcaAbaAberta`, `btOrdFavClick`, `btAddFavClick` e mais 2 |
| `bsAppMenu1ChangePage` | D | Ao trocar de página no menu do programa, reaplica as cores fixas e atualiza os monitores. | `SelecionaAppMenuItem`; `bsAppMenu1.OnChange` |
| `bsAppMenu1Click` | D | Repassa para `bsAppMenu1Items1Click(Sender)`. | evento OnClick, `pnlAppMenuColuna.OnClick` |
| `bsAppMenu1Items10Click` | D | Pede o fechamento do programa. | `btAppMenuItemClick` |
| `bsAppMenu1Items1Click` | D | Ajusta a página Sobre e recarrega a lista de monitores. | `bsAppMenu1ChangePage`, `bsAppMenu1Click` |
| `bsAppMenu1Items3Click` | D | Repassa para `fTransmitir.Show`. | `btAppMenuItemClick` |
| `bsAppMenu1Items6Click` | D | Abre o formulário de contato no navegador (item do menu do programa). | `btAppMenuItemClick` |
| `bsAppMenu1Items7Click` | D | Verifica se há nova versão do programa ou do banco, com barra de progresso. | `btAppMenuItemClick` |
| `bsknbtn1Click` | D | Abre a página de doação no navegador (botão "Doar"). | `bsknbtn1.OnClick` |
| `bsRibbon1Buttons0Click` | D | Abre a Busca Rápida e executa a música escolhida. | `FormKeyUp`; `btRibBusca.OnClick` |
| `bsRibbon1Buttons3Click` | D | Abre o formulário de contato no navegador (botão do ribbon). | `btRibContato.OnClick` |
| `bsRibbon1Buttons4Click` | D | Abre as Opções no menu do programa. | `btRibAppMenu.OnClick` |
| `bsRibbon1Buttons5Click` | D | Abre a Ajuda no tópico da janela ou página ativa. | `FormKeyUp`; `btRibHelp.OnClick` |
| `bsSkinSpeedButton23Click` | D | Abre o formulário de erros no navegador (botão "Reportar Erro"). | `bsSkinSpeedButton23N.OnClick`, `bsSkinSpeedButton23.OnClick` |
| `bsSkinSpeedButton37Click` | D | Abre o formulário de erros no navegador (botão "Reportar Erro"). | `bsSkinSpeedButton37.OnClick` |
| `bsSkinSpeedButton6NClick` | D | Repassa para `abreLetraMusicaAlbum(629,DM.qrHINOSN.FieldByName('ID').AsInteger)` (botão "Em Sequência"). | `bsSkinSpeedButton6N.OnClick` |
| `btAddFavClick` | D | Adiciona a página ativa aos favoritos. | `btAddFav.OnClick`, `miAddFav.OnClick` |
| `btAppMenuClick` | P | Abre ou fecha o menu do programa. | `CliqueIconeMenu`; `btAppMenu.OnClick` |
| `btAppMenuItemClick` | P | Mostra a página do item ou executa o comando dele. | `CriaAppMenuItens` |
| `btAppMenuItemEnter` | P | Realça o item sob o mouse. | `CriaAppMenuItens` |
| `btAppMenuItemLeave` | P | Tira o realce quando o mouse sai mesmo do item. | `CriaAppMenuItens` |
| `btAppMenuVoltarClick` | P | Fecha o menu do programa. | `CliqueSetaVoltar`; `btAppMenuVoltar.OnClick` |
| `btDelFavClick` | D | Remove a página ativa dos favoritos. | `btDelFav.OnClick`, `miDelFav.OnClick` |
| `btErroClick` | D | Abre o formulário de sugestão no navegador (botão "Sugira uma Música"). | `btErro.OnClick` |
| `btOrdFavClick` | D | Abre a ordenação dos favoritos quando há ao menos dois. | `btOrdFav.OnClick`, `AlterarOrdem1.OnClick` |
| `btRibAbasClick` | P | Abre o menu de abas do ribbon. | `btRibAbas.OnClick` |
| `btwsCloseClick` | D | Fecha o programa. | `btwsClose.OnClick` |
| `btwsDownloadClick` | D | Repassa para `verVersao()`. | `btwsDownload.OnClick` |
| `btwsMaximizedClick` | D | Maximiza ou restaura; no Linux usa `EstaMaximizado` em vez dos estilos de janela do Windows. | `fmIniciando.Arranca`, `pnlfmBarraTituloFormDblClick`; `btwsMaximized.OnClick` |
| `btwsMinimizeClick` | D | Minimiza a janela; no Linux por `WindowState`. | `btwsMinimize.OnClick` |
| `btwsMouseDown` | D | Imagem de botão pressionado na barra de título. | `btwsMinimize.OnMouseDown`, `btwsMaximized.OnMouseDown` e mais 2 |
| `btwsMouseUp` | D | Volta à imagem de realce. | `btwsMinimize.OnMouseUp`, `btwsMaximized.OnMouseUp` e mais 2 |
| `carregaFavoritos` | D | Lê o `favoritos.xml` uma vez (o DM já cria o dataset aberto) e refaz a galeria, com ícone, e o menu de favoritos, sem duplicar itens de menu. | `fmFavoritos.Image1Click`, `fmFavoritos.imgFavBtDownClick`, `fmFavoritos.imgFavBtUpClick`, `ogFavoritosItemClick` e mais 7 |
| `bsFavoritosShow` | P | Carrega os favoritos ao abrir a aba Favoritos da faixa, como o `bsRibbon1ChangePage` do Delphi. | `bsFavoritos.OnShow` (ligado no `FormCreate`) |
| `ckMesmaJanelaClick` | D | Grava na configuração `[Config] ckMesmaJanela`. | `ckMesmaJanela.OnClick` |
| `CliqueIconeMenu` | P | Repassa o clique ao botão do menu. | `GarantePaineisMenu` |
| `confereAbasAbertas` | D | Renumera o menu de abas e esconde a área quando não resta nenhuma. | `FormKeyUp`, `abrePagina`, `FechaAbaConteudo` e mais 2 |
| `ConfigAresta` | P | Cria e posiciona uma aresta, com o cursor dela. | `CriaArestasRedimensionamento` |
| `ControleLivre` | P | Campo com `Tag = 9999` fica com as setas. | `FormKeyUp` |
| `CorBotaoMenu` | P | Cor do botão de menu ou voltar, com o mesmo realce das abas do ribbon. | `PintaIconeMenu`, `PintaSetaVoltar` |
| `CriaAbasConteudo` | P | Cria a faixa de abas desenhada pelo programa e esconde a do Qt. | `FormCreate` |
| `CriaAbasRibbon` | P | Cria a faixa azul (`TfmFaixaAbas`), a linha de base, os separadores e a rolagem do ribbon. | `FormCreate` |
| `CriaAppMenuItens` | P | Cria os 11 itens do menu do programa, no lugar do `TbsAppMenu` do skin. | `FormCreate` |
| `CriaArestasRedimensionamento` | P | Cria quatro arestas invisíveis para redimensionar a janela sem borda. | `FormCreate` |
| `CriaBarraGrade` | P | Cria a barra de rolagem de uma grade da Bíblia ou da Busca Bíblica. | `AjustaGradeBiblia`, `tsBuscaBiblicaShow` |
| `CriaGlyphMenuApp` | P | Ícone de grade 3×3 do botão do menu. | `FormCreate` |
| `DefineTituloBarra` | P | Troca o título e só repinta se ele mudou. | `fmIniciando.Arranca`, `marcaAbaAberta`, `confereAbasAbertas` |
| `DesenhaGlyphJanela` | P | Desenha o ícone de minimizar/maximizar/restaurar/fechar. | `FormCreate`, `btwsMaximizedClick` |
| `DigitandoTexto` | P | Com foco num campo de texto, Ctrl+V e outros atalhos são do campo. | `FormKeyUp` |
| `DumpAppButtonInfo` | P | Diagnóstico do botão do menu (`LOUVORJA_DEBUGZ=1`). | `fmIniciando.Arranca`, `FormCreate` |
| `edtKeyUp` | D | Ctrl+A e Ctrl+T selecionam todo o campo. | `fmBuscaMusica.txtBuscaKeyUp`, `RichEdit1KeyUp`, `txtUrlVideoOn2KeyUp`, `txtUrlVideoOn3KeyUp` e mais 2; `txtNomeVideoOn3.OnKeyUp`, `mmPainelD.OnKeyUp` e mais 11 |
| `EscondeAppMenu` | P | Fecha o menu do programa e devolve os botões rápidos; o ribbon volta à aba de antes do menu, ou a Coletâneas sem aba de conteúdo aberta. | `FormKeyUp`, `btAppMenuClick`, `btAppMenuVoltarClick`, `btAppMenuItemClick` e mais 2 |
| `EstaAtiva` | P | Diz se a janela é o alvo da tecla. | `FormKeyUp` |
| `EstaMaximizado` | P | Maximizado pela geometria (o `WindowState` no Qt é assíncrono). | `AtualizaArestasRedimensionamento`, `IniciaRedimensionamento`, `pnlfmBarraTituloFormMouseDown` |
| `FechaAbaConteudo` | P | Fecha a aba e mostra a próxima, ou a tela inicial. | `fmIniciando.Arranca`, `AbaConteudoMouseUp` |
| `focoAplicacao` | D | Habilita ou esmaece os botões da barra de título conforme o foco. | `ApplicationActivate`, `ApplicationDeactivate` |
| `FormActivate` | D | Sem ação; a inicialização está no `fmIniciando`. | evento OnActivate |
| `FormAtiva` | P | Janela que recebe a tecla: a do controle remoto, se houver, ou a ativa. | `FormKeyUp` |
| `FormClose` | D | Grava as Anotações e pede o encerramento. | evento OnClose |
| `FormCreate` | D | Liga eventos globais, temporizadores e contraste; monta tudo que no Delphi era do skin: abas do ribbon e de conteúdo, barra de letras, calendários, opção de tema, grade de vídeos e ajustes de altura. | evento OnCreate |
| `FormDestroy` | D | Encerra downloads e chamadas pendentes, grava anotações, sincroniza a Avulsa, apaga o `dir_temp` e libera os caches. | evento OnDestroy |
| `FormKeyUp` | D | Teclas globais (ESC, F-teclas, setas, passador de slides) para todas as janelas; a ação depende da janela e da página ativas. | `fmArquivosExcesso.FormKeyUp`, `fmArquivosFalta.FormKeyUp`, `fmBuscaMusica.FormKeyUp`, `fmEditorSlides.FormKeyUp` e mais 23; evento OnKeyUp |
| `FormMouseWheelDown` | D | Encaminha a roda do mouse para baixo ao `MouseWheel` comum. | evento OnMouseWheelDown |
| `FormMouseWheelUp` | D | Encaminha a roda do mouse para cima ao `MouseWheel` comum. | evento OnMouseWheelUp |
| `FormResize` | D | Refaz cartões, grade da Bíblia e menu do programa na nova largura. | evento OnResize |
| `GaranteJanelaVisivel` | P | Reaplica visibilidade, geometria e frente depois do arranque. | `fmIniciando.Arranca`, `TimerJanelaTimer` |
| `GaranteMaximizada` | P | Confirma a geometria maximizada depois do `Show`. | `fmIniciando.Arranca` |
| `IniciaRedimensionamento` | P | Solta o tamanho fixo que o LCL Qt6 impõe ao form `bsNone` e pede ao gerenciador de janelas o redimensionamento pela aresta (`QWindow_startSystemResize`). | `ConfigAresta` |
| `InstalaGanchoRoda` | D | Gancho de roda do Windows; vazio no Linux de propósito, porque o Qt já entrega a roda ao controle sob o mouse. | `FormCreate` |
| `ItemIndexDaPaginaAtiva` | P | Item do menu correspondente à página aberta. | `MostraAppMenu` |
| `JanelaExposta` | P | A janela nativa está mesmo na tela (`QWidget_windowHandle` + `isExposed`). | `TimerJanelaTimer` |
| `LarguraAba` | P | Largura estimada da aba pelo texto (no LCL `TTabSheet.Width` é a do cliente). | `PaginaMenuAtiva` |
| `LigaPaineisDaJuncao` | P | Liga `PainelDaJuncaoPaint` aos painéis das páginas (até 3 níveis). | `CriaAbasConteudo` |
| `marcaAbaAberta` | D | Atualiza título, menu de abas, galeria e botões de favoritos conforme a página ativa. | `tsHinarioNShow`, `tsHinarioShow`, `tsItensAgendadosShow`, `abrePagina` e mais 17 |
| `MargemGruposKvantum` | P | 3 px de margem lateral nos grupos do ribbon, só no Kvantum; o grupo cresce os mesmos 6 px. | `FormCreate` |
| `mnAbreFavoritoClick` | D | Seleciona na galeria o favorito do menu. | `carregaFavoritos` |
| `mnFechaAbaClick` | D | Fecha a aba atual. | `mnFechaAba.OnClick` |
| `mnFechaTodasAbasClick` | D | Fecha todas as abas e volta ao ribbon de Coletâneas. | `fmIniciando.Arranca`; `mnFechaTodasAbas.OnClick` |
| `mnSelecionaAbaClick` | D | Ativa a aba escolhida no menu. | `abrePagina` |
| `MostraAppMenu` | P | Abre o menu do programa por cima da janela. | `fmIniciando.Arranca`, `btAppMenuClick`, `bsRibbon1Buttons4Click` |
| `MouseWheel` | D | Rola a área sob o mouse: posição do `TScrollBox` ou registro da grade, na janela ativa; o passo vem de `SPI_GETWHEELSCROLLLINES` (`LCLIntf`, no Qt6 `QApplication.wheelScrollLines`); pula controles escondidos ou sem janela nativa. | `fmListaMusica.FormMouseWheelDown`, `fmListaMusica.FormMouseWheelUp`, `FormMouseWheelDown`, `FormMouseWheelUp` e mais 2 |
| `ogFavoritosItemClick` | D | Abre a página escolhida na galeria de favoritos; ignora a lista sem seleção. | `ogFavoritos.OnClick` |
| `ogFavoritosDrawItem` | P | Desenha cada favorito com o ícone (`DM.ico_16x16`) e o nome, como a galeria do Delphi. | `ogFavoritos.OnDrawItem` (ligado no `FormCreate`) |
| `OrganizaAppMenu` | P | Mede os textos e posiciona itens e página do menu; item oculto não ocupa lugar, como no `TbsAppMenu`. | `MostraAppMenu`, `desenvolvedor`, `FormResize` |
| `PageControl1MudouAba` | P | Agenda a volta da aba correta quando o LCL troca a página por conta própria. | `CriaAbasConteudo` |
| `PaginaMenuAtiva` | D | Ativa a página do ribbon e a vinculada à aba, repinta a barra de abas e ajusta rótulos e subtítulo. | `fmIniciando.Arranca`, `tsHinarioNShow`, `tsHinarioShow`, `tsItensAgendadosShow` e mais 20 |
| `PainelDaJuncaoPaint` | P | Cobre a linha de cima do relevo do painel encostado na faixa e repinta a faixa se a cor sob a aba ativa mudou (mesma exceção da Busca Bíblica do `AbaConteudoPaint`). | `LigaPaineisDaJuncao` |
| `PintaIconeMenu` | P | Desenha o ícone do botão do menu. | `GarantePaineisMenu` |
| `pnlfmBarraTituloFormDblClick` | D | Duplo clique na barra de título maximiza ou restaura. | evento OnDblClick, `pnlfmTituloRib.OnDblClick` e mais 3 |
| `pnlfmBarraTituloFormMouseDown` | D | Arrasta a janela pela barra de título; no Linux por `NCLBUTTONDOWN_Title`. | evento OnMouseDown, `pnlfmTituloRib.OnMouseDown` e mais 3 |
| `pnlfmSubTituloRibClick` | D | Reexecuta o `OnShow` da página ativa pelo subtítulo do ribbon. | evento OnClick |
| `pnlfmSubTituloRibMouseLeave` | D | Restaura as cores do subtítulo. | evento OnMouseLeave |
| `pnlfmSubTituloRibMouseMove` | D | Realça o subtítulo com as cores do layout. | evento OnMouseMove |
| `RealcaAbaConteudo` | P | Guarda a aba e o "x" realçados; repinta só quando mudam. | `AbaConteudoMouseDown`, `AbaConteudoMouseMove`, `AbaConteudoMouseLeave` |
| `RealceBotaoMenuEntra` | P | Liga o realce do botão de menu; repinta só na mudança. | `GarantePaineisMenu` |
| `RealceBotaoMenuSai` | P | Desliga o realce do botão de menu. | `GarantePaineisMenu` |
| `RegistraLinhasRibbon` | P | Registra os painéis de Sorteio, Relógio, cronômetros, Texto Interativo e Anotações. | `FormCreate` |
| `RemoveGanchoRoda` | D | Par do `InstalaGanchoRoda`; vazio no Linux. | `FormDestroy` |
| `RestartApplication` | D | Reabre o programa: libera a instância única antes, para a nova cópia não se recusar a abrir. | `fmIniciando.Arranca`, `CbTemaChange` |
| `RestauraAbaFrente` | P | Reativa a página que deveria estar à frente e a repinta. | `PageControl1MudouAba`, `FechaAbaConteudo` |
| `RolaSozinho` | D | Lista os controles que já tratam a roda do mouse; só o gancho do Windows usa. | sem uso atual |
| `SelecionaAppMenuItem` | P | Ativa um item e mostra a página dele. | `fmIniciando.Arranca`, `MostraAppMenu`, `btAppMenuItemClick`, `bsRibbon1Buttons4Click` |
| `seTamanhoTituloChange` | D | Repassa para `gravaParam('Musicas', 'Tamanho Titulo', TComboBox(Sender).Text)`. | `seTamanhoTitulo.OnChange` |
| `spServerClick` | D | Abre no navegador o endereço do servidor. | `spServer.OnClick` |
| `TBotaoJanela.Create` | P | Cria o botão de minimizar, maximizar ou fechar da barra de título própria. | LCL/FPC (redefinição de método herdado) |
| `TeclaRemota` | P | Tecla do controle remoto entregue ao tratamento de teclas (antes o `keybd_event` era vazio no Linux). | `fmTransmitir.EnviaTecla` |
| `TfmColorButton.PintaBarra` | P | Desenha o botão de cor como o `toolmenubutton` do skin do Delphi: barra de 8 px com a cor, seta à direita, plano e com realce do mouse. | `Paint` |
| `TimerFocoListaTick` | P | Devolve o foco à lista quando nenhuma projeção está aberta; confere uma segunda vez. | `FocaListaMusica` |
| `TimerJanelaTimer` | P | Rede de segurança do arranque: até 3 tentativas de mostrar a janela retirada pelo gerenciador de janelas; registra "Janela principal fora da tela". | `fmIniciando.Arranca` |
| `WndProc` | D | Só repassa ao herdado; as mensagens do Windows não existem no Linux. | LCL/FPC (redefinição de método herdado) |

## Músicas, hinários, busca e coletâneas

Listas do ribbon e das páginas de música, incluindo a barra de letras A–Z.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abreArquivoMusica` | D | Abre o áudio de uma música; se o arquivo faltar, faz a pergunta única e tenta de novo. Aceita o `.mp3` antigo no lugar do `.opus`. | `lit_modItem_textoClick`, `bsSkinSpeedButton13Click`, `bsSkinSpeedButton13NClick`, `bsSkinSpeedButton3NClick` e mais 2 |
| `abreLetra` | D | Abre a janela Letra já posicionada na música, com o termo buscado preenchido. | `lit_modItem_textoClick`, `bsSkinSpeedButton12Click`, `bsSkinSpeedButton12NClick`, `btMusicaLetraClick` e mais 1 |
| `abreVerificacaoArquivos` | D | Abre a verificação do acervo inteiro ("Verificar tudo"). | `abreArquivoMusica`, `fechaMusicaEVerifica` |
| `AchaTexto` | P | Busca sem diferenciar maiúsculas em `UnicodeString` (o `FindText` do Delphi). | `Localizar` |
| `AjustaLarguraCamposDBGrid` | D | Iguala a largura das colunas ao texto do título (grades do modo desenvolvedor e do editor). | `fmEditorSlides.Text2CDS`, `btExecSQLClick`, `bsSkinTabSheet5Show`, `bsSkinTabSheet6Show` e mais 5 |
| `avisaArquivosNaoBaixados` | D | Um aviso só com tudo que continuou faltando. | `abreArquivoMusica`, `fmMusica.verificaArquivosDaMusica` |
| `resolveArquivosFaltando` | D | A pergunta única de arquivos em falta; em "Baixar esta", baixa a lista inteira numa passada. | `abreArquivoMusica`, `fmMusica.verificaArquivosDaMusica` |
| `atualizaIgnoreAlbum` | D | Recalcula os álbuns ignorados (inclui o Hinário 1996 na primeira vez) e os leva à tabela `_ALBUM_IGNORAR`. | `dmComponentes.tmrVersaoTimer`, `fmIniciando.Arranca`, `bsSkinButton45Click`, `bsSkinButton46Click` e mais 1 |
| `bgDoxologiaCateButtonClicked` | D | Troca a categoria de Músicas por Categorias e recarrega a lista. | `bgDoxologiaCate.OnClick` |
| `bsPopupMenuFavoritosPopup` | D | Carrega os favoritos antes de mostrar o menu. | evento OnPopup |
| `bsSkinButton1Click` | D | Valida e grava a alteração de uma coletânea personalizada (botão "Salvar"). | `bsSkinButton1.OnClick` |
| `bsSkinButton46Click` | D | Ativa o Hinário 1996, retirando-o dos álbuns ignorados (botão "Ativar Hinário"). | `bsSkinButton46.OnClick` |
| `bsSkinSpeedButton12Click` | D | Abre a letra do hino selecionado. | `bsSkinSpeedButton12.OnClick` |
| `bsSkinSpeedButton12NClick` | D | Abre a letra do hino selecionado do Hinário 1996. | `bsSkinSpeedButton12N.OnClick` |
| `bsSkinSpeedButton13Click` | D | Abre só o áudio do hino (cantado ou playback). | `bsSkinSpeedButton13.OnClick`, `bsSkinSpeedButton3.OnClick` |
| `bsSkinSpeedButton13NClick` | D | Abre só o áudio do hino do Hinário 1996 (botão "Playback"). | `bsSkinSpeedButton13N.OnClick` |
| `bsSkinSpeedButton14Click` | D | Abre a página `tsBuscaMusica` (botão "Localizar Músicas"). | `bsSkinSpeedButton14.OnClick` |
| `bsSkinSpeedButton16Click` | D | Abre a página `tsDoxologia`. | `bsSkinSpeedButton16.OnClick` |
| `bsSkinSpeedButton20Click` | D | Abre a página `tsPersonalizadas` (botão "Colet. Personalizadas"). | `bsSkinSpeedButton20.OnClick` |
| `bsSkinSpeedButton24Click` | D | Adiciona várias coletâneas personalizadas de uma vez (botão "Adicionar Várias"). | `bsSkinSpeedButton24.OnClick` |
| `bsSkinSpeedButton2Click` | D | Abre a página `tsMusicasInfantis` (botão "Músicas Infantis"). | `bsSkinSpeedButton2.OnClick` |
| `bsSkinSpeedButton3NClick` | D | Abre só o áudio do hino do Hinário 1996 (outro botão) (botão "Cantado"). | `bsSkinSpeedButton3N.OnClick` |
| `bsSkinSpeedButton46Click` | D | Explica que a coletânea é excluída pelo botão direito (botão "Excluir"). | `bsSkinSpeedButton46.OnClick`, `Excluir2.OnClick` |
| `bsSkinSpeedButton4Click` | D | Abre a página `tsDiversas` (botão "Coletâneas Diversas"). | `bsSkinSpeedButton4.OnClick` |
| `bsSkinSpeedButton59Click` | D | Abre a página `tsBuscaMusica` (botão "Localizar Músicas"). | `bsSkinSpeedButton59.OnClick` |
| `bsSkinSpeedButton6Click` | D | Repassa para `abreLetraMusicaAlbum(712,DM.qrHINOS.FieldByName('ID').AsInteger)` (botão "Em Sequência"). | `bsSkinSpeedButton6.OnClick` |
| `bsSkinSpeedButton7Click` | D | Adiciona uma pasta como coletânea personalizada (botão "Adicionar Pasta"). | `bsSkinSpeedButton7.OnClick` |
| `btAbreColJAClick` | D | Abre a página `tsJA`. | `btAbreColJA.OnClick` |
| `btAbreHinosClick` | D | Abre a página `tsHinario`. | `btAbreHinos.OnClick` |
| `btAbreHinosNClick` | D | Abre a página `tsHinarioN`. | `btAbreHinosN.OnClick` |
| `btAddColetPersoClick` | D | Valida e adiciona uma coletânea personalizada. | `bsSkinSpeedButton7Click`, `btPersoClipBoardClick`; `btAddColetPerso.OnClick` |
| `btAddColPersoClick` | D | Mostra ou esconde o painel "Adicionar" das personalizadas. | `btAddColPerso.OnClick` |
| `btAltColPersoClick` | D | Mostra ou esconde o painel "Alterar" das personalizadas. | `sbClickPerso`, `Modificar1Click`; `btAltColPerso.OnClick` |
| `btMusicaAudioMusicaClick` | D | Abre só o áudio da música (cantado ou playback). | `btMusicaAudioMusicaPB.OnClick`, `btMusicaAudioMusica.OnClick` |
| `btMusicaLetraClick` | D | Abre a letra da música selecionada. | `btMusicaLetra.OnClick` |
| `btPersoClipBoardClick` | D | Cria coletâneas a partir dos caminhos na área de transferência. | `FormKeyUp`; `btPersoClipBoard.OnClick` |
| `btRibFavoritosClick` | P | Abre o menu de favoritos do ribbon. | `btRibFavoritos.OnClick` |
| `buscaMusicas` | D | Monta e executa a busca com filtros, coletâneas e letra inicial; mostra o total e a prévia. | `dmComponentes.tmrBuscaTimer`, `tsBuscaMusicaShow`, `txtBuscaChange` |
| `CarregaIconesCartoes` | P | Põe os ícones nos cartões dessas grades. | `tsMusicasInfantisShow`, `tsDoxologiaShow` |
| `cbColetaneasPersoChange` | D | Preenche o painel "Alterar" com a coletânea escolhida. | `sbClickPerso`, `bsSkinButton1Click`, `Modificar1Click`; `cbColetaneasPerso.OnChange` |
| `ckgColetaneasClick` | D | Grava as coletâneas consideradas e refaz a busca. | `ckgColetaneasItemClick` |
| `ckgColetaneasItemClick` | P | Repassa ao `OnClick` do Delphi, porque o LCL avisa por item. | `ckgColetaneas.OnItemClick` |
| `ckgFiltrosClick` | D | Grava os filtros da busca e a refaz. | `ckgFiltrosItemClick` |
| `ckgFiltrosItemClick` | P | Repassa ao `OnClick` do Delphi, porque o LCL avisa por item. | `ckgFiltros.OnItemClick` |
| `ckMusicaFundoTransparenteClick` | D | Grava na configuração `[Musicas] FundoTransparente`. | `ckMusicaFundoTransparente.OnClick` |
| `ckMusicaJanelaClick` | D | Grava na configuração `[Musicas] MonitorTelaCheia`. | `ckMusicaJanela.OnClick` |
| `ckMusicaNumeroHinoClick` | D | Grava na configuração `[Musicas] NumeroHino`. | `ckMusicaNumeroHino.OnClick` |
| `ckMusicaOperadorClick` | D | Grava na configuração `[Musicas] ModoOperador`. | `ckMusicaOperador.OnClick` |
| `ckMusicaRetornoClick` | D | Liga a tela de retorno e ajusta a altura do grupo. | `ckMusicaRetorno.OnClick` |
| `ckMusicaTopoClick` | D | Grava na configuração `[Musicas] Topo`. | `ckMusicaTopo.OnClick` |
| `corCampoBusca` | D | Campo de busca em vermelho quando não há resultado (a barra de rolagem da grade, que o Delphi escondia, é automática no LCL). | `fmBuscaMusica.txtBuscaChange`, `txtHinoChange`, `txtHinoNChange`, `carregaBiblia` e mais 2 |
| `CorContornoAba` | P | Cor do contorno das abas desenhadas, derivada da página para valer nos temas claro e escuro. | `LetrasPaint`, `MolduraLetrasPaint`, `AbaConteudoPaint` |
| `corFundoMusicaChangeColor` | D | Grava `[Musicas] Cor Fundo`. | `corFundoMusica.OnChangeColor` |
| `corTextoAuxMusicaChangeColor` | D | Grava `[Musicas] Cor Texto Aux`. | `corTextoAuxMusica.OnChangeColor` |
| `corTextoMusicaChangeColor` | D | Grava `[Musicas] Cor Texto`. | `corTextoMusica.OnChangeColor` |
| `corTituloMusicaChangeColor` | D | Grava `[Musicas] Cor Titulo`. | `corTituloMusica.OnChangeColor` |
| `CriaBarraLetras` | P | Cria a barra "Todas/A–Z" e a moldura da lista em Localizar Músicas, desenhadas em `TPaintBox` no lugar do `TTabControl` do Qt, e liga a lista por `LigaGradeLista`. | `FormCreate` |
| `dbctrlMusicasClick` | D | Executa a ação do botão clicado no cartão de música (slides, áudio, letra…). | `fmListaMusica.CliqueItem`; `dbctrlDoxologiaMusicas.OnClick`, `Panel6.OnClick` e mais 16 |
| `DBGrid1DblClick` | D | Executa o hino selecionado conforme a opção "Slide Cantado/Playback/Sem Áudio". | `FormKeyUp`, `txtHinoKeyPress`; `DBGrid1.OnDblClick` |
| `DBGrid1NDblClick` | D | Igual ao `DBGrid1DblClick`, no Hinário 1996. | `txtHinoNKeyPress`; `DBGrid1N.OnDblClick` |
| `DBGrid2CellClick` | D | Mostra a prévia da música selecionada em Localizar Músicas e habilita os botões dela. | `DBGrid2KeyUp`, `buscaMusicas`; `DBGrid2.OnCellClick` |
| `DBGrid2DblClick` | D | Executa a música selecionada com slides. | `FormKeyUp`, `DBGrid2KeyDown`, `txtBuscaKeyPress`; `DBGrid2.OnDblClick` |
| `DBGrid2DrawColumnCell` | D | Desenha os ícones da grade direto da lista de imagens; criar um bitmap por célula pintada era lento. | `DBGrid2.OnDrawColumnCell` |
| `DBGrid2KeyDown` | P | Enter/setas na grade da Localizar Músicas. | `DBGrid2.OnKeyDown` |
| `DBGrid2KeyUp` | D | Atualiza a prévia depois de navegar pelo teclado. | `DBGrid2.OnKeyUp` |
| `DBGrid2PrepareCanvas` | P | Realce cinza da linha atual como no Delphi (36 níveis a partir da cor da página), mudando só o pincel; no Qt era o azul do estilo. | `LigaGradeLista` (Localizar Músicas, Hinário, Hinário 1996 e Vídeos Personalizados) |
| `GradeListaRoda` | P | Roda do mouse nas listas como no `TrataRodaMouse` do Delphi: o registro atual passa da parte visível em 3 linhas e a lista rola junto (no LCL andava 1 registro dentro da tela); soma a roda fracionada do touchpad. | `LigaGradeLista` |
| `DBGrid4DblClick` | D | Abre o vídeo personalizado selecionado. | `btVidOnlPExec.OnClick`, `DBGrid4.OnDblClick` e mais 1 |
| `DBGridDrawColumnCell` | D | Alarga a coluna quando o conteúdo não cabe. | `fmEditorSlides.dbGridDrawColumnCell`, `fmMusica.DBGrid1DrawColumnCell`, `fmMusica.dbGridDrawColumnCell`; `bsSkinDBGrid2.OnDrawColumnCell`, `bsSkinDBGrid1.OnDrawColumnCell` e mais 4 |
| `Excluir1Click` | D | Remove a coletânea personalizada do menu, com confirmação. | `Excluir1.OnClick` |
| `Excluir3Click` | D | Remove o vídeo personalizado, com confirmação. | `btVidOnlPExcluir.OnClick`, `Excluir3.OnClick` |
| `ExcluirTodas1Click` | D | Remove todas as coletâneas personalizadas; os arquivos ficam. | `ExcluirTodas1.OnClick` |
| `fExibeColetaneas` | D | Monta os cartões de álbuns de um tipo na largura disponível. | `tsJAShow`, `tsDiversasShow` |
| `fExibeColetaneasPerso` | D | Monta os cartões (`TCardAlbum`) das Coletâneas Personalizadas, com capa e menu, na largura disponível; capa ausente/inválida ou pasta não localizada aparecem no rodapé do cartão. | `tsPersonalizadasShow` |
| `FiltraColetPerso` | P | Filtro das Coletâneas Personalizadas (o FPC não aceita `LIKE` em `Filter`). | `tsPersonalizadasShow`, `bsSkinButton1Click` |
| `formataTexto` | D | Retira os colchetes do texto e põe em negrito o trecho marcado (rótulo da letra auxiliar), pelo `uTextoRico`; posições contadas em caracteres (`UTF8Length`). | `fmLetra.abreLetra`, `txtHinoChange`, `txtHinoNChange`, `buscaMusicas` |
| `gradeCartoesResize` | P | Calcula linhas e colunas das grades de Infantis e Doxologia (`ClientHeight/60`, `ClientWidth/350`, como o Delphi). | `FormCreate` |
| `gridAlbAtDblClick` | D | Repassa para `MoveAlbunsSelecionados(gridAlbAt, True)`. | `bsSkinSpeedButton17.OnClick`, `gridAlbAt.OnDblClick` |
| `gridAlbInatDblClick` | D | Repassa para `MoveAlbunsSelecionados(gridAlbInat, False)`. | `bsSkinSpeedButton21.OnClick`, `gridAlbInat.OnDblClick` |
| `imgFundoMusicaEnter` | D | Mostra o caminho completo durante a edição. | `imgFundoMusica.OnEnter` |
| `imgFundoMusicaExit` | D | Grava a imagem de fundo padrão das músicas. | `imgFundoMusica.OnExit` |
| `importColetaneasPerso` | D | Leva as coletâneas do XML do usuário para a tabela do banco, usada nas buscas. | `fmIniciando.Arranca`, `bsSkinButton1Click`, `btAddColetPersoClick`, `Excluir1Click` e mais 1 |
| `LetraNoPonto` | P | Índice da letra sob o mouse. | `LetrasMouseDown`, `LetrasMouseMove` |
| `LetraRetangulo` | P | Retângulo de cada letra: "Todas" com 52 px e as demais com até 42 px, encolhendo na janela estreita. | `LetraNoPonto`, `LetrasPaint`, `MolduraLetrasPaint` |
| `LetrasMouseDown` | P | Seleciona a letra clicada e refaz a busca. | `CriaBarraLetras` |
| `LetrasMouseLeave` | P | Tira o realce da barra de letras. | `CriaBarraLetras` |
| `LetrasMouseMove` | P | Realça a letra sob o mouse; só repinta quando ela muda. | `CriaBarraLetras` |
| `LetrasPaint` | P | Pinta a barra de letras: aba ativa, realce do mouse e contorno. | `CriaBarraLetras` |
| `Localizar` | D | Realça no texto o termo buscado e conta as ocorrências; busca em UTF-16 para os acentos não deslocarem a seleção. | `fmLetra.txtLocalizChange` |
| `Modificar1Click` | D | Abre o painel "Alterar" na coletânea clicada. | `Modificar1.OnClick` |
| `MolduraLetrasPaint` | P | Pinta o quadro da lista, com a linha de cima aberta sob a letra ativa. | `CriaBarraLetras` |
| `MostraListaMusica` | P | Mostra a Lista de Músicas e espera o fechamento sem `ShowModal`, para a projeção continuar recebendo teclas no Linux. | `sbClick`, `btMusicaSlideMusicaClick`, `sbClickPerso` |
| `MoveAlbunsSelecionados` | P | Ativa/desativa álbuns com `CommitRetaining` (a mudança se perdia ao fechar). | `gridAlbAtDblClick`, `gridAlbInatDblClick` |
| `qtItens` | D | Texto da contagem de resultados (nenhum, singular ou plural). | `fmBuscaMusica.txtBuscaChange`, `txtHinoChange`, `txtHinoNChange`, `tsColetaneasOnlinePersoShow` e mais 4 |
| `RemoveAcento` | D | Retira acentos; converte para UTF-16 porque em UTF-8 cada letra acentuada ocupa mais de um byte. | `termo_busca` |
| `sbAlinhMusicaChange` | D | Repassa para `gravaParam('Musicas', 'Alinhamento', inttostr(sbAlinhMusica.ItemIndex))`. | `sbAlinhMusica.OnChange` |
| `sbClick` | D | Abre o álbum clicado. | `fExibeColetaneas`; `bsButtonModel.OnClick` |
| `sbClickPerso` | D | Abre a coletânea personalizada clicada: arquivo direto, ou a pasta na `fmListaMusica`, levando a capa do cartão. | `fExibeColetaneasPerso` |
| `sbMusicaAreaExtendidaChange` | D | Grava o monitor da projeção de músicas. | `sbMusicaAreaExtendida.OnChange` |
| `sbMusicaOperadorAreaExtendidaChange` | D | Grava o monitor da Tela do Operador. | `sbMusicaOperadorAreaExtendida.OnChange` |
| `sbMusicaRetornoAreaExtendidaChange` | D | Grava o monitor da Tela de Retorno. | `sbMusicaRetornoAreaExtendida.OnChange` |
| `tabLetrasChange` | D | Repassa para `txtBuscaChange(Sender)`. | `LetrasMouseDown`; `tabLetras.OnChange` |
| `TCardAlbum.Create` | P | Cria o cartão de álbum e sua imagem de capa. | `fExibeColetaneas` |
| `TCardAlbum.Destroy` | P | Libera a capa. | LCL/FPC (redefinição de método herdado) |
| `termo_busca` | D | Normaliza o termo: sem acento, minúsculo e com `*` como curinga. | `fmBuscaMusica.txtBuscaChange`, `txtHinoChange`, `txtHinoNChange`, `buscaMusicas` e mais 1 |
| `tsBuscaMusicaShow` | D | Abre Localizar Músicas: restaura filtros e coletâneas marcadas e refaz a busca. | evento OnShow |
| `tsDiversasShow` | D | Abre Coletâneas Diversas e monta os cartões na primeira vez. | evento OnShow |
| `tsDoxologiaShow` | D | Abre Músicas por Categorias e carrega a categoria escolhida. | `bgDoxologiaCateButtonClicked`; evento OnShow |
| `tsHinarioNShow` | D | Abre o Hinário 1996: ativa o ribbon, confere se o álbum está ativado e refaz a busca. | `bsSkinButton46Click`; `tsHinarioN.OnShow` |
| `tsHinarioShow` | D | Abre o Hinário: ativa o ribbon, marca a aba, refaz a busca e põe o foco no campo. | `tsHinario.OnShow` |
| `tsJAShow` | D | Abre Coletâneas e monta os cartões dos álbuns na primeira vez. | evento OnShow |
| `tsMusicasInfantisShow` | D | Abre Músicas Infantis e carrega a lista. | evento OnShow |
| `tsPersonalizadasShow` | D | Abre Coletâneas Personalizadas: lê o XML do usuário na 1ª vez (`CarregaXMLUsuario`) e refaz os cartões. | `txtBuscaColetPesoChange`, `bsSkinButton1Click` e mais 6; evento OnShow |
| `txtAbrirColet2Enter` | D | Mostra o caminho completo enquanto o campo é editado (alterar coletânea). | `Modificar1Click`; `txtAbrirColet2.OnEnter` |
| `txtAbrirColet2Exit` | D | Sugere o nome da coletânea pelo arquivo e volta o caminho à forma relativa. | `txtAbrirColet2.OnExit` |
| `txtAbrirColetEnter` | D | Mostra o caminho completo enquanto o campo é editado (nova coletânea). | `txtAbrirColet.OnEnter` |
| `txtAbrirColetExit` | D | Sugere o nome da coletânea pelo arquivo e volta o caminho à forma relativa. | `bsSkinButton1Click`, `btAddColetPersoClick`, `bsSkinSpeedButton7Click`, `btPersoClipBoardClick`; `txtAbrirColet.OnExit` |
| `txtBuscaChange` | D | Reinicia o `tmrBusca` quando a busca automática está ligada, para não consultar a cada tecla. | `tabLetrasChange`, `ckgColetaneasClick`, `ckgFiltrosClick`; `txtBusca.OnChange` |
| `txtBuscaColetPesoChange` | D | Refaz os cartões das Coletâneas Personalizadas com o filtro digitado. | `txtBuscaColetPeso.OnChange` |
| `txtBuscaKeyDown` | D | Setas ↑/↓ andam nos resultados sem tirar o foco do campo nem refazer o filtro. | `txtBusca.OnKeyDown` |
| `txtBuscaKeyPress` | D | Enter executa a música selecionada. | `txtBuscaColetPeso.OnKeyPress`, `txtBusca.OnKeyPress` |
| `txtCapaColet2Enter` | D | Mostra o caminho completo da capa durante a edição. | `txtCapaColet2.OnEnter` |
| `txtCapaColet2Exit` | D | Volta o caminho da capa à forma relativa. | `txtCapaColet2.OnExit` |
| `txtCapaColetEnter` | D | Mostra o caminho completo da capa durante a edição. | `txtCapaColet.OnEnter` |
| `txtCapaColetExit` | D | Volta o caminho da capa à forma relativa. | `txtCapaColet.OnExit` |
| `txtHinoChange` | D | Busca do Hinário por número ou nome a cada tecla; atualiza contagem, cor do campo e prévia. | `tsHinarioShow`; `txtHino.OnChange` |
| `txtHinoKeyPress` | D | Enter executa o hino selecionado. | `txtHino.OnKeyPress` |
| `txtHinoNChange` | D | Mesma busca do `txtHinoChange`, no Hinário 1996. | `tsHinarioNShow`; `txtHinoN.OnChange` |
| `txtHinoNKeyPress` | D | Enter executa o hino selecionado do Hinário 1996. | `txtHinoN.OnKeyPress` |
| `txtHinoResize` | P | Reposiciona campo e caixa de opções do Hinário, que no Delphi ficavam num `TGridPanel`. | `txtHino.OnResize`, `txtHinoN.OnResize` |

## Projeção, slides e monitores

Abertura das janelas de projeção, escolha de monitor e conversão de slides.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abreLetraMusica` | D | Entrada única da projeção de música; a trava `AbrindoMusica` ignora um segundo pedido durante a abertura. | `LouvorJA.OnSmokeMusicaTimer`, `fmEditorSlides.btProjetaClick`, `fmIniciando.Arranca`, `fmLetra.tbSlideMClick` e mais 10 |
| `abreLetraMusicaAlbum` | D | Projeta um álbum em sequência, com operador e retorno. | `fmListaMusica.bsSkinSpeedButton6Click`, `bsSkinSpeedButton6Click`, `bsSkinSpeedButton6NClick` |
| `abreLetraMusicaInterno` | P | Corpo do `abreLetraMusica` do Delphi; o público ganhou uma guarda (`AbrindoMusica`) contra abertura dupla. | `abreLetraMusica` |
| `abreSlidesArquivo` | D | Abre uma apresentação do usuário no modo pedido pela `Tag` (cantado, playback, sem áudio ou só áudio). | `fmListaMusica.CliqueItem` |
| `abreSlidesPasta` | D | Monta a fila com as apresentações de uma pasta e a reproduz, pareando playbacks. | `fmListaMusica.bsSkinSpeedButton6Click` |
| `agendaVerificacaoArquivos` | P | Agenda o `fechaMusicaEVerifica` na fila assíncrona; durante a abertura quem agenda é o `abreLetraMusica`. | `abreLetraMusica`, `fmMusica.carregaMusica` |
| `descartaEscDaPergunta` | P | Faz o `FormKeyUp` ignorar o soltar do Esc que respondeu a pergunta, para não pedir o fechamento dos slides. | `avisaArquivosNaoBaixados`, `resolveArquivosFaltando` |
| `EscPressionado` | P | Um novo Esc cancela o descarte acima. | `descartaEscDaPergunta`, `FormKeyUp` |
| `fechaMusicaEVerifica` | P | Fecha a música e abre a verificação do acervo, fora do `FormActivate` (no Delphi, `WM_VERIFICA_ARQUIVOS`). | `agendaVerificacaoArquivos` |
| `ajustaImagem` | D | Cobre o painel com a imagem, mantendo a proporção, e a alinha numa das nove posições. | `fmEditorSlides.btRes0Click`, `fmEditorSlides.carregaImagem`, `fmEditorSlides.carregaSlide`, `carregaConfiguracoes` e mais 5 |
| `bsSkinButton2Click` | D | Restaura a formatação padrão do texto das músicas, com confirmação (botão "Restaurar"). | `bsSkinButton2.OnClick` |
| `bsSkinButton47Click` | D | Restaura o tamanho do texto da tela de retorno, com confirmação (botão "Restaurar"). | `bsSkinButton47.OnClick` |
| `bsSkinSpeedButton1Click` | D | Abre o Editor de Slides (botão "Editor de Músicas"). | `bsSkinSpeedButton1.OnClick` |
| `btHinoSlideMusicaClick` | D | Executa os slides do hino (cantado ou playback). | `DBGrid1DblClick`; `btHinoSlideMusica.OnClick`, `btHinoSlideMusicaPB.OnClick` e mais 1 |
| `btHinoSlideMusicaNClick` | D | Executa os slides do hino do Hinário 1996. | `DBGrid1NDblClick`; `btHinoSlideMusicaN.OnClick`, `btHinoSlideMusicaPBN.OnClick` e mais 1 |
| `btMusicaSlideMusicaClick` | D | Executa os slides da música achada em Localizar Músicas; música da web abre o vídeo. | `DBGrid2DblClick`; `btMusicaSlideMusica.OnClick`, `btMusicaSlideMusicaPB.OnClick` e mais 1 |
| `CaminhoDoLja` | P | Converte o caminho gravado no `.lja` para o disco local. | `copiaArquivoParaSlides` |
| `CaminhoOrigem` | P | Converte o caminho do banco para o disco local ao copiar slides. | `copiaSlidesParaArquivo` |
| `carrega_monitores` | D | Preenche a grade de monitores das Opções. | `bsAppMenu1Items1Click`, `identifica_monitores` |
| `ckFadeFormClick` | D | Grava na configuração `[Config] FadeForm`. | `ckFadeForm.OnClick` |
| `ckMonitorJanelaClick` | D | Grava na configuração `[Config] MonitorTelaCheia`. | `ckMonitorJanela.OnClick` |
| `ckMusicaTituloSlideClick` | D | Grava na configuração `[Musicas] TituloSlide`. | `ckMusicaTituloSlide.OnClick` |
| `ckSlideFormatPersoExtClick` | D | Grava na configuração `[Musicas] ExternoPersonalizado`. | `ckSlideFormatPersoExt.OnClick` |
| `ckSlideImgFormatPersoClick` | D | Liga o fundo personalizado dos slides e ajusta a altura do grupo. | `ckSlideImgFormatPerso.OnClick` |
| `ckSlideTxtFormatPersoClick` | D | Liga a formatação de texto personalizada e ajusta a altura do grupo. | `ckSlideTxtFormatPerso.OnClick` |
| `copiaArquivoParaSlides` | D | Lê um arquivo de slides para o dataset; arquivo que não é UTF-8 válido é tratado como CP1252, o formato do Delphi. | `fmEditorSlides.Text2CDS`, `Button1Click`, `fmMusica.carregaSlides` |
| `copiaDadosTelaExtendida` | D | Copia o conteúdo das prévias para todas as janelas de projeção abertas. | `fmListaMusica.FormActivate`, `RichEditChange`, `carregaConfiguracoes`, `cbCronoElClick` e mais 17 |
| `copiaSlidesParaArquivo` | D | Grava os slides em `.slja` (CP1252 e separador `\`, como o Delphi); mede os tempos por um canal só de decodificação e troca o arquivo no fim. | `fmEditorSlides.CDS2Text` |
| `copiaTextoParaSlides` | D | Transforma texto simples em slides, um por linha; a barra vertical vira quebra de linha dentro do slide. Ajusta a quantidade de registros à de linhas. | `fmMusica.carregaSlides` |
| `DescartaForm` | P | Libera uma projeção já fechada (`ReleaseComponent`) e zera o ponteiro global; fim do vazamento de 120 → 300 MB. | `FormKeyUp`, `abreLetraMusicaInterno`, `abreLetraMusicaAlbum`, `btplFecharClick` |
| `ehNomePlayback` | D | Reconhece o sufixo "-PB" no nome do arquivo e devolve o nome sem ele. | `fmListaMusica.FormActivate`, `abreSlidesPasta` |
| `expandirArea` | D | Abre ou fecha a projeção de uma tela (Bíblia, Relógio, Sorteio…) no monitor escolhido, conforme o botão. | `fmListaMusica.btExp_MenuMusicasClick`, `FormKeyUp`; `btExp_BibliaBusca.OnClick`, `btExp_Biblia.OnClick` e mais 6 |
| `ExportarMusica` | D | Exporta uma música do banco como `.slja`, com imagens e áudio. | `ExportarMusicaClick` |
| `ExportarMusicaClick` | D | Descobre a música do botão ou menu clicado e chama o `ExportarMusica`. | `btExportarMusica.OnClick`, `btExportarHinoN.OnClick` e mais 1 |
| `extraiAudioSlides` | D | Extrai para a pasta temporária a faixa de áudio de um `.slja`, ou acha o arquivo do `.lja`. | `abreSlidesArquivo` |
| `fadeJanela` | D | Esmaece ou mostra uma janela em prazo fixo, sem depender da velocidade do computador; com o fade desligado aplica direto. | `fmIniciando.Arranca`, `fmLiturgia.FormClose`, `abreLetraMusicaInterno`, `abreLetraMusicaAlbum` e mais 11 |
| `FocaListaMusica` | P | Agenda a volta do foco à Lista de Músicas. | `fmMusica.FormClose` |
| `identifica_monitores` | D | Mostra o número em cada monitor, reaproveitando os formulários criados. | `monitores`; `bsSkinButton42.OnClick` |
| `IndiceMonitor` | P | Índice do monitor configurado; o que não existe vira o principal. | `abreLetraMusicaInterno`, `abreLetraMusicaAlbum`, `abreVideoOn`, `abreVideoLocal` e mais 2 |
| `leGeralSlides` | D | Lê só o `slides.lja` de um `.slja` para saber título e faixa de áudio, sem extrair o pacote inteiro. | `slidesTemAudio`, `extraiAudioSlides` |
| `lista_monitores` | D | Vetor com posição e tamanho dos monitores, refeito a cada chamada. | `carrega_monitores`, `monitorInfo`, `IndiceMonitor` |
| `mmPopMonitorClick` | D | Grava o monitor escolhido no menu do botão de projetar. | `monitores`; `mmPopMonitor1.OnClick` |
| `monitor_bt_label` | D | Legenda do botão de projetar com o monitor configurado. | `fmListaMusica.FormActivate`, `carregaConfiguracoes`, `mmPopMonitorClick` |
| `monitor_tp_config` | D | Seção da configuração correspondente ao botão de projetar. | `mmPopMonitorClick`, `expandirArea`, `monitor_bt_label` |
| `monitores` | D | Refaz os menus e combos de escolha de monitor. | `fmIniciando.Arranca`, `fmListaMusica.btExp_MenuMusicasContextPopup`, `identifica_monitores` |
| `MonitorExiste` | P | Diz se o monitor configurado está ligado. | `expandirArea`, `IndiceMonitor` |
| `monitorInfo` | D | Posição e tamanho de um monitor; índice inválido devolve a área de trabalho. | `abreLetraMusicaInterno`, `PreparaOperador`, `abreLetraMusicaAlbum`, `player` e mais 7 |
| `preparaArquivoSlides` | D | Extrai o `.slja` para uma pasta temporária e devolve o `slides.lja`; vazio se não for apresentação. | `abreSlidesArquivo`, `abreSlidesPasta`, `processaArquivo`, `fmMusica.acaoArquivo` |
| `PreparaOperador` | P | Tela do Operador maximizada com borda, como no Delphi: posiciona na área útil do monitor escolhido, mostra e então maximiza (o port antigo a abria em tela cheia sem borda). | `abreLetraMusicaInterno`, `abreLetraMusicaAlbum` |
| `slidesTemAudio` | D | Diz se a apresentação tem áudio. | `fmListaMusica.FormActivate` |
| `TelaAtivaMudou` | P | Confere contraste e largura dos campos numéricos ao trocar de janela. | `FormCreate` |

## Player e áudio

Player do rodapé, que comanda BASS e `mpv`.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AtualizaTempoPlayer` | P | "mm:ss / mm:ss" (ou com horas); só troca o texto quando o exibido muda; a duração aparece depois de 7 s estável. | `dmComponentes.tmrPlayerTimer` |
| `audioComAlternativaMp3` | D | Devolve o `.mp3` de mesmo nome quando o banco aponta um `.opus` ausente; atende bibliotecas da versão anterior. | `fmArquivosFalta.verificaArquivos`, `abreArquivoMusica`, `bsSkinButton44Click`, `ExportarMusica` e mais 2 |
| `avisaCodecAusente` | D | Avisa que falta codec e oferece abrir no programa padrão; no Linux não acontece, porque o vídeo é do `mpv`. | `player` |
| `btInstalarCodecsClick` | D | Repassa para `ShellExecute(handle, nil, PChar(URL_CODECS), nil, nil, SW_MAXIMIZE)`. | `btInstalarCodecs.OnClick` |
| `btplFecharClick` | D | Fecha o player e as janelas de projeção, conforme a origem (vídeo, áudio ou MCI). | `dmComponentes.tmrPlayerTimer`, `playerBass`, `playerBassTick`, `player` e mais 1; `btplFechar.OnClick` |
| `btplPauseClick` | D | Pausa o que estiver tocando. | `fmTransmitir.Executar`; `btplPause.OnClick` |
| `btplPlayClick` | D | Retoma o que estiver pausado. | `fmTransmitir.Executar`; `btplPlay.OnClick` |
| `carregaPluginsBass` | D | Carrega os plug-ins do BASS da pasta do programa (`libbassopus.so`); sem eles não há Opus. | `fmEditorSlides.carregaMusica`, `playerBass`, `tocaAudioES`, `bsSkinButton44Click` e mais 2 |
| `ckPlayerAudioClick` | D | Grava na configuração `[Player] Audio`. | `ckPlayerAudio.OnClick` |
| `ckPlayerTelaCheiaClick` | D | Grava na configuração `[Player] MonitorTelaCheia`. | `ckPlayerTelaCheia.OnClick` |
| `fechaPlayerBass` | D | Para e libera o canal do player interno, sem `BASS_Free` (derrubaria o áudio das outras telas). | `LouvorJA.OnSmokeBassTimer`, `playerBass`, `player`, `btplFecharClick` |
| `LimpaTempoPlayer` | P | Zera tempo, duração e detecção de vídeo ao vivo. | `abreVideoOn`, `abreVideoLocal`, `btplFecharClick` |
| `mciErroDeCodec` | D | Distingue falta de codec de arquivo ausente ou inválido; só tem efeito com o MCI do Windows. | `player` |
| `pbPlayerMouseUp` | D | Clique na barra do player muda a posição do áudio ou do vídeo; sem efeito em transmissão ao vivo. | `pbPlayer.OnMouseUp` |
| `player` | D | Abre um arquivo no player interno: áudio pelo BASS, vídeo pelo `mpv`; encerra antes o que estiver tocando. | `abrirArquivo` |
| `PlayerAoVivo` | P | Diz se o vídeo é ao vivo: a duração mudou sozinha duas vezes. | `dmComponentes.tmrPlayerTimer`, `pbPlayerMouseUp` |
| `playerBass` | D | Abre um arquivo de áudio no BASS e inicia o player interno (barra, botões e `tmrPlayer`). | `LouvorJA.OnSmokeBassTimer`, `player` |
| `playerBassTick` | D | A cada tique atualiza a barra e o tempo do player de áudio e o fecha no fim. | `dmComponentes.tmrPlayerTimer` |
| `pnlPlayerResize` | P | Em janela estreita o tempo vai para depois do Fechar, sem cobrir os botões. | `AtualizaTempoPlayer`; evento OnResize |
| `sbPlayerAreaExtendidaChange` | D | Grava o monitor do player de arquivos. | `sbPlayerAreaExtendida.OnChange` |

## Vídeos on-line e grade de vídeos

Catálogo, vídeos personalizados e abertura no `mpv`.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abreVideoLocal` | P | Vídeo local do player de arquivos vai para o `mpv` (`fmVideoOn.AbreArquivo`). | `player` |
| `abreVideoOn` | D | Abre um vídeo do YouTube no monitor configurado, conferindo a internet e os parâmetros. | `bgOnlVideosButtonClicked`, `GradeVideosAbre`, `DBGrid4DblClick`, `btMusicaSlideMusicaClick` e mais 4 |
| `atualiza_coletaneas_web` | D | Baixa o catálogo on-line numa thread (`uBaixaCatalogo`), sem travar a tela; pedido igual ao atual é ignorado e outro fica pendente. | `tsColetaneasOnlineShow`, `CatalogoBaixado`, `bgOnlCanaisButtonClicked`, `bgOnlPlaylistsButtonClicked` e mais 4 |
| `bgOnlCanaisButtonClicked` | D | Seleciona um canal e lista as playlists dele; no port o índice sai do item selecionado do `TListBox`. | `bgOnlCanais.OnClick` |
| `bgOnlListaDrawItem` | P | Item da lista de canais/listas com miniatura e nome. | `tsDoxologiaShow`, `lista_coletaneas_web` |
| `bgOnlPlaylistsButtonClicked` | D | Seleciona uma playlist e lista os vídeos dela. | `bgOnlPlaylists.OnClick` |
| `bgOnlVideosButtonClicked` | D | Abre o vídeo da lista; a tela usa a grade de cartões, e o `TListBox` fica escondido. | `bgOnlVideos.OnClick` |
| `bsSkinButton24Click` | D | Atualiza as playlists do canal selecionado (botão "Atualizar Listas de Reprodução"). | `bsSkinButton24.OnClick` |
| `bsSkinButton25Click` | D | Repassa para `atualiza_coletaneas_web('canais')` (botão "Atualizar Canais"). | `bsSkinButton25.OnClick` |
| `bsSkinButton26Click` | D | Atualiza os vídeos da playlist selecionada (botão "Atualizar Vídeos"). | `bsSkinButton26.OnClick` |
| `bsSkinSpeedButton58Click` | D | Abre a página `tsColetaneasOnline` (botão "Vídeos On-line"). | `bsSkinSpeedButton58.OnClick` |
| `bsSkinSpeedButton60Click` | D | Atualiza todo o catálogo on-line, com confirmação (botão "Atualizar Tudo"). | `bsSkinSpeedButton60.OnClick` |
| `bsSkinSpeedButton61Click` | D | Repassa para `btAbreSaveVideoOn(txtUrlVideoOn)` (botão "Salvar Link"). | `bsSkinSpeedButton61.OnClick` |
| `bsSkinSpeedButton62Click` | D | Encerra o vídeo on-line aberto (botão "Fechar Vídeo"). | `bsSkinSpeedButton64.OnClick`, `bsSkinSpeedButton63.OnClick` e mais 1 |
| `bsSkinSpeedButton66Click` | D | Repassa para `btAbreSaveVideoOn(txtUrlVideoOn2)` (botão "Salvar Link"). | `bsSkinSpeedButton66.OnClick` |
| `bsSkinSpeedButton68Click` | D | Repassa para `btExecVideoOn(txtUrlVideoOn3, false)` (botão "Executar"). | `bsSkinSpeedButton68.OnClick` |
| `btAbreSaveVideoOn` | D | Leva o endereço digitado para "Vídeos Personalizados", pronto para salvar. | `bsSkinSpeedButton61Click`, `bsSkinSpeedButton66Click` |
| `btAddVideoOn3Click` | D | Valida e grava um vídeo em Personalizados. | `txtUrlVideoOn3KeyUp`; `btAddVideoOn3.OnClick` |
| `btColetaneasOnlinePersoClick` | D | Abre a página `tsColetaneasOnlinePerso`. | `btAbreSaveVideoOn`; `btColetaneasOnlinePerso.OnClick` |
| `btExecVideoOn` | D | Valida o endereço ou ID e abre o vídeo. | `btUrlVideoOnClick`, `btUrlVideoOn2Click`, `bsSkinSpeedButton68Click` |
| `btSuporteYouTubeClick` | P | Opções > baixar/atualizar o suporte ao YouTube. | `btSuporteYouTube.OnClick` |
| `btUrlVideoOn2Click` | D | Repassa para `btExecVideoOn(txtUrlVideoOn2)`. | `txtUrlVideoOn2KeyUp`; `btUrlVideoOn2.OnClick` |
| `btUrlVideoOnClick` | D | Repassa para `btExecVideoOn(txtUrlVideoOn)`. | `txtUrlVideoOnKeyUp`; `btUrlVideoOn.OnClick` |
| `CatalogoBaixado` | P | Aplica o SQL do catálogo na thread principal e libera a thread. | `atualiza_coletaneas_web` |
| `ckPlayerVideoClick` | D | Grava na configuração `[Player] Video`. | `ckPlayerVideo.OnClick` |
| `ckVideoOnJanelaClick` | D | Grava na configuração `[Videos Online] MonitorTelaCheia`. | `ckVideoOnJanela.OnClick` |
| `CopiarLink1Click` | D | Copia o endereço do vídeo personalizado. | `btVidOnlPCopiarLink.OnClick`, `CopiarLink1.OnClick` |
| `CriaGradeVideos` | P | Cria a `TGradeVideos`; pré-carga do link ao parar o mouse; abre o vídeo. | `FormCreate` |
| `EstilizaBotoesOnline` | P | Cores fixas nos botões de atualizar de Vídeos On-line, que no tema escuro ficavam quase pretos sobre a página clara. | `abrePagina` |
| `ExtractBase64Data` | D | Remove o cabeçalho `data:` da imagem em base64. | `lista_coletaneas_web` |
| `getVideoID` | D | Extrai o ID do YouTube de uma URL ou devolve o próprio ID. | `lit_modItem_textoClick`, `btExecVideoOn`, `btAddVideoOn3Click` |
| `GradeVideosAbre` | P | Cria a `TGradeVideos`; pré-carga do link ao parar o mouse; abre o vídeo. | `CriaGradeVideos` |
| `GradeVideosPreCarrega` | P | Cria a `TGradeVideos`; pré-carga do link ao parar o mouse; abre o vídeo. | `CriaGradeVideos` |
| `IndicaAtualizacaoCatalogo` | P | Status discreto e botões desabilitados durante o download. | `atualiza_coletaneas_web`, `CatalogoBaixado` |
| `lista_coletaneas_web` | D | Preenche canais, playlists ou vídeos a partir do banco, com as miniaturas; os vídeos vão para a `TGradeVideos`. | `tsColetaneasOnlineShow`, `CatalogoBaixado`, `bgOnlCanaisButtonClicked`, `bgOnlPlaylistsButtonClicked` |
| `OrdenaNatural` | P | `CustomSort` com `ComparaNatural`. | `lista_coletaneas_web` |
| `ppVideosOnPersoPopup` | D | Cancela o menu quando não há vídeo selecionado. | evento OnPopup |
| `SaveBase64ImageToFile` | D | Decodifica a miniatura em base64 vinda do banco e grava em arquivo; usa a unit `base64` do FPC no lugar do `NetEncoding`. | `lista_coletaneas_web` |
| `sbVideoOnAbreLiturgiaChange` | D | Grava como a liturgia abre os vídeos (`[Videos Online] Player Liturgia`). | `sbVideoOnAbreLiturgia.OnChange` |
| `sbVideoOnAreaExtendidaChange` | D | Grava o monitor dos vídeos on-line. | `sbVideoOnAreaExtendida.OnChange` |
| `tsColetaneasOnlinePersoShow` | D | Abre Vídeos Personalizados e carrega a lista do XML do usuário (`CarregaXMLUsuario`). | evento OnShow |
| `CarregaXMLUsuario` | P | Lê `videosOnUsuario.xml` ou `coletaneasUsuario.xml` no dataset do DM (fecha antes, senão o `LoadFromFile` não lê nada). Arquivo com 0 byte começa vazio; ilegível guarda uma cópia `.corrompido` e avisa em PT-BR. | `tsColetaneasOnlinePersoShow`, `tsPersonalizadasShow` |
| `tsColetaneasOnlineShow` | D | Abre Coletâneas On-line e lista os canais. | evento OnShow |
| `txtUrlVideoOn2KeyUp` | D | Enter abre o vídeo digitado; mantém os atalhos comuns do campo. | `txtUrlVideoOn2.OnKeyUp` |
| `txtUrlVideoOn3KeyUp` | D | Enter adiciona o vídeo aos Personalizados. | `txtUrlVideoOn3.OnKeyUp` |
| `txtUrlVideoOnKeyUp` | D | Enter abre o vídeo digitado. | `txtUrlVideoOn.OnKeyUp` |

## Bíblia e Busca Bíblica

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AjustaGradeBiblia` | P | Distribui as grades de livros, capítulos e versículos e liga o recálculo de linhas e colunas ao tamanho de cada grade. | `fmIniciando.Arranca`, `FormResize`, `tsBibliaShow`, `GridPanel74Resize` |
| `BibliaGradeResize` | P | Linhas e colunas das grades da Bíblia pelo tamanho atual, com as medidas do Delphi (livros 75×75, capítulos 40×40, versículos 80, histórico 90); completa a última linha só quando as colunas mudam e mantém o livro/capítulo atual. | `OnResize` das quatro grades, `AjustaGradeBiblia` |
| `GridPanel74Resize` | P | Redistribui as grades quando a página da Bíblia muda de tamanho sem a janela mudar (faixa de abas que aparece ao abrir a primeira aba). | `GridPanel74.OnResize` |
| `aSort` | D | Ordenação simples de vetor de inteiros. | `formataIntervaloNum` |
| `bsSkinButton20Click` | D | Exclui a passagem selecionada do histórico da Bíblia (botão "Excluir Selecionado"). | `bsSkinButton20.OnClick` |
| `bsSkinSpeedButton10Click` | D | Abre a página `tsBuscaBiblica` (botão "Busca Bíblica"). | `bsSkinSpeedButton10.OnClick` |
| `bsSkinSpeedButton9Click` | D | Abre a página `tsBiblia` (botão "Bíblia Sagrada"). | `bsSkinSpeedButton9.OnClick` |
| `btBibBusVersAntClick` | D | Projeta o resultado anterior da Busca Bíblica. | `FormKeyUp`; `btBibBusVersAnt.OnClick` |
| `btBibBusVersSegClick` | D | Projeta o resultado seguinte da Busca Bíblica. | `FormKeyUp`; `btBibBusVersSeg.OnClick` |
| `btBibLocalizaClick` | D | Repassa para `carregaBiblia('BUS')`. | `txtBibLocalizaKeyPress`; `btBibLocaliza.OnClick` |
| `btBibVersAntClick` | D | Versículo anterior, voltando capítulo e livro e pulando os registros vazios da grade. | `FormKeyUp`, `fmTransmitir.Executar`; `btBibVersAnt.OnClick` |
| `btBibVersSegClick` | D | Versículo seguinte, avançando capítulo e livro e pulando os registros vazios da grade. | `FormKeyUp`, `fmTransmitir.Executar`; `btBibVersSeg.OnClick` |
| `btLimparBBuscaClick` | D | Limpa o texto da Busca Bíblica na prévia, na projeção e na transmissão. | `btLimparBBusca.OnClick` |
| `btLimparClick` | D | Limpa o texto da Bíblia na prévia, na projeção e na transmissão. | `btLimpar.OnClick` |
| `busBibliaCapituloChange` | D | Repassa para `DM.qrBIBLIA_CAPITULOS.Locate('CAPITULO',(busBibliaCapitulo.ItemIndex+1),[])`. | `busBibliaCapitulo.OnChange` |
| `busBibliaCapituloExit` | D | Confirma o capítulo digitado e carrega os versículos. | `busBibliaCapitulo.OnExit` |
| `busBibliaLivroChange` | D | Repassa para `DM.qrBIBLIA_LIVROS.Locate('ID',(busBibliaLivro.ItemIndex+1),[])`. | `busBibliaLivro.OnChange` |
| `busBibliaLivroExit` | D | Confirma o livro digitado e carrega os capítulos. | `busBibliaLivro.OnExit` |
| `busBibliaVersiculoChange` | D | Repassa para `carregaBiblia('VSC')`. | `btBibVersAntClick`, `btBibVersSegClick`; `busBibliaVersiculo.OnChange` |
| `busBibliaVersiculoKeyPress` | D | Enter projeta o versículo ou o intervalo digitado (ex.: `3-5,8`). | `DBCtrlGridBibliaHistoricoClick`; `busBibliaVersiculo.OnKeyPress` |
| `Button5Click` | D | Marca todos os livros do filtro da Busca Bíblica. | `Button5.OnClick` |
| `Button6Click` | D | Desmarca todos os livros do filtro (botão "Nenhum"). | `Button6.OnClick` |
| `Button7Click` | D | Marca só o Antigo Testamento. | `Button7.OnClick` |
| `Button8Click` | D | Marca só o Novo Testamento. | `Button8.OnClick` |
| `Button9Click` | D | Inverte os livros marcados (botão "Inverter"). | `Button9.OnClick` |
| `capituloEmBranco` | D | `registroEmBranco` aplicado à grade de capítulos. | `btBibVersAntClick`, `btBibVersSegClick`, `DBCtrlGridBibliaCapituloClick` |
| `carregaBiblia` | D | Carrega versões, livros, capítulos, versículos ou o resultado da busca, conforme o tipo pedido. | `tsBuscaBiblicaShow`, `busBibliaVersiculoChange`, `btBibLocalizaClick`, `dblBibVersao2Change` e mais 5 |
| `cbBibliaHistoricoClick` | D | Mostra ou esconde o histórico da Bíblia, grava e refaz o texto. | `pnlBibliaHistoricoClose`; `cbBibliaHistorico.OnClick` |
| `ckLivros2ClickCheck` | D | Espelha na lista principal o filtro de livros. | `ckLivros2.OnClickCheck` |
| `ckLivrosClickCheck` | D | Espelha no painel o filtro de livros. | `ckLivros.OnClickCheck` |
| `completaColunasCapitulos` | D | Completa a grade de capítulos com registros vazios, para alinhar as colunas. | `carregaBiblia`, `inicializaBiblia` |
| `completaColunasGrade` | D | Acrescenta registros vazios à consulta para a grade de cartões fechar a última linha; no `TSQLQuery` isso exige cuidado para o registro não ir ao banco. Os brancos anteriores são desfeitos com `CancelUpdates`, não apagados: o registro incluído e apagado ficava na memória até a consulta fechar. | `completaColunasCapitulos`, `completaColunasLivros`, `BibliaGradeResize` |
| `completaColunasLivros` | D | Repassa para `completaColunasGrade(DM.qrBIBLIA_LIVROS, DBCtrlGridBibliaLivro, 'ID')`. | `carregaBiblia`, `inicializaBiblia` |
| `DBCtrlGridBibliaBuscaClick` | D | Projeta o resultado clicado na Busca Bíblica e o envia à transmissão. | `btBibBusVersAntClick`, `btBibBusVersSegClick`, `dblBibVersao2Change`; `DBCtrlGridBibliaBusca.OnClick`, `DBCtrlGridBibliaBusca_pnl.OnClick` e mais 2 |
| `DBCtrlGridBibliaBuscaPaintPanel` | D | Realça o resultado projetado. | `DBCtrlGridBibliaBuscaClick`; `DBCtrlGridBibliaBusca.OnPaintPanel` |
| `DBCtrlGridBibliaCapituloClick` | D | Seleciona o capítulo e carrega os versículos. | `busBibliaCapituloExit`, `btBibVersAntClick`, `btBibVersSegClick`, `DBCtrlGridBibliaHistoricoClick` e mais 1; `DBCtrlGridBibliaCapitulo.OnClick`, `DBCtrlGridBibliaCapitulo_pnl.OnClick` e mais 2 |
| `DBCtrlGridBibliaCapituloPaintPanel` | D | Realça o capítulo selecionado e o projetado; deixa os vazios sem cor. | `DBCtrlGridBibliaCapituloClick`; `DBCtrlGridBibliaCapitulo.OnPaintPanel` |
| `DBCtrlGridBibliaHistoricoClick` | D | Volta a uma passagem do histórico. | `DBCtrlGridBibliaHistorico.OnClick`, `txtBibliaHistoricoPassagem.OnClick` e mais 1 |
| `DBCtrlGridBibliaHistoricoPaintPanel` | D | Realça no histórico a passagem projetada. | `DBCtrlGridBibliaHistoricoClick`; `DBCtrlGridBibliaHistorico.OnPaintPanel` |
| `DBCtrlGridBibliaLivroClick` | D | Seleciona o livro e carrega os capítulos. | `busBibliaLivroExit`, `btBibVersAntClick`, `btBibVersSegClick`, `DBCtrlGridBibliaHistoricoClick` e mais 1; `DBCtrlGridBibliaLivro.OnClick`, `DBCtrlGridBibliaLivro_pnl.OnClick` e mais 3 |
| `DBCtrlGridBibliaLivroPaintPanel` | D | Pinta o livro com a cor do grupo e realça o selecionado. | `DBCtrlGridBibliaLivroClick`; `DBCtrlGridBibliaLivro.OnPaintPanel` |
| `DBCtrlGridBibliaVersiculoClick` | D | Projeta o versículo clicado, envia à transmissão e guarda no histórico. | `fmIniciando.Arranca`, `busBibliaVersiculoKeyPress`, `btBibVersAntClick`, `btBibVersSegClick` e mais 2; `DBCtrlGridBibliaVersiculo.OnClick`, `DBCtrlGridBibliaVersiculo_pnl.OnClick` e mais 2 |
| `DBCtrlGridBibliaVersiculoPaintPanel` | D | Realça os versículos projetados e o selecionado. | `busBibliaVersiculoKeyPress`, `DBCtrlGridBibliaVersiculoClick`; `DBCtrlGridBibliaVersiculo.OnPaintPanel` |
| `dblBibVersao2Change` | P | Troca a versão da Busca Bíblica e refaz a busca. | `dblBibVersao2Click`; `dblBibVersao2.OnChange` |
| `dblBibVersao2Click` | D | Repassa para `dblBibVersao2Change(Sender)`. | `dblBibVersao2.OnClick` |
| `dblBibVersaoChange` | P | Troca a versão da Bíblia pelo valor do combo, porque o `OnClick` lia o registro antigo. | `fmIniciando.Arranca`; `dblBibVersao.OnChange` |
| `dblBibVersaoClick` | D | Troca a versão da Bíblia mantendo livro e capítulo e recarrega as grades. | `dblBibVersaoChange`; `dblBibVersao.OnClick` |
| `formataIntervaloNum` | D | Transforma uma lista de números em intervalos legíveis (`1-3, 5`). | `busBibliaVersiculoKeyPress` |
| `GarantePreviaBiblia` | P | Cria os rótulos da prévia dentro do `pnlBiblia`. | `ajustaTexto` |
| `geraIntervaloNum` | D | Expande `3-5,8` para a lista de números. | `carregaBiblia`, `busBibliaVersiculoKeyPress` |
| `GetStrNumber2` | D | Mantém dígitos, vírgula, ponto e vírgula e hífen, para intervalos de versículos. | `carregaBiblia`, `busBibliaVersiculoKeyPress` |
| `inicializaBiblia` | D | Escolhe versão e livro iniciais e carrega as grades na primeira vez. | `tsBibliaShow`, `fmTransmitir.Executar` |
| `livroEmBranco` | D | `registroEmBranco` aplicado à grade de livros. | `btBibVersAntClick`, `btBibVersSegClick`, `DBCtrlGridBibliaLivroClick` |
| `maiorLista` | D | Maior número de uma lista separada por vírgula. | `btBibVersSegClick` |
| `menorLista` | D | Menor número positivo de uma lista separada por vírgula. | `btBibVersAntClick` |
| `pnlBibliaHistoricoClose` | D | "x" do título do Histórico: desmarca "Exibir Histórico" e esconde o painel. | `pnlBibliaHistorico.OnFechar` |
| `primeiroIntervaloNum` | D | Primeiro número de um intervalo já expandido. | `carregaBiblia`, `DBCtrlGridBibliaVersiculoClick` |
| `registroEmBranco` | D | Diz se o registro atual é um dos vazios que completam a última linha da grade da Bíblia. | `capituloEmBranco`, `livroEmBranco` |
| `termo_busca_biblia` | P | Busca sem acento na Bíblia (que não tem coluna sem acento) e apóstrofo dobrado no SQL. | `carregaBiblia` |
| `tsBibliaShow` | D | Abre a Bíblia, ajusta a grade e inicializa versão, livro e capítulo. | `fmIniciando.Arranca`; evento OnShow |
| `tsBuscaBiblicaShow` | D | Abre a Busca Bíblica: monta a lista de livros e a versão na primeira vez e liga a barra de rolagem da grade. | evento OnShow |
| `txtBibLocalizaKeyPress` | D | Enter dispara a busca bíblica. | `txtBibLocaliza.OnKeyPress` |
| `txtBibLocalizaResize` | P | Aumenta o painel da Busca Bíblica quando o campo do estilo é mais alto. | `txtBibLocaliza.OnResize` |

## Liturgia e guia Avulsa

A semana mora em `liturgia.ja`/`liturgia.json`; a Avulsa, num pacote `.llja` próprio.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abreIniLiturgia` | D | Documento próprio e recém-lido para quem vai gravar; prefere o JSON e recorre ao INI, convertendo a codificação. | `lerParam`, `liturgiaParaLeitura`, `apagaParam`, `btCopiaLitSelClick` e mais 4 |
| `abreLljaExterno` | D | Abre na Avulsa um `.llja` vindo do gerenciador de arquivos, sem tocar no pacote guardado. | `processaArquivo` |
| `AjustaPaineisFormatar` | P | Refaz as grades dos painéis "Formatar…" na largura útil do estilo, evitando rolagem horizontal. | `FormCreate` |
| `AnotacaoRica` | P | O editor ativo tem formatação rica disponível. | `cbColorRTxtIChangeColor`, `cbColorTxtIChangeColor`, `btfsBoldClick`, `btfsItalicClick` e mais 9 |
| `apagaItemLiturgia` | D | Remove um item. O painel é escondido e marcado em `FPaineisApagados`, não liberado, porque o clique pode ter vindo dele. | `fmLiturgia.btDelClick`, `btApagaLitSelClick` |
| `arqAnotacoesLiturgia` | P | Caminho do `.rtf` das anotações do dia. | `LiturgiaCalendarClick`, `RichEdit1Exit` |
| `avulsaTemConteudo` | D | Diz se a Avulsa tem itens; anotações não contam. | `pedeSincronizaAvulsa`, `sincronizaAvulsaNoPacote`, `garanteArquivosAvulsa` |
| `bsSkinSpeedButton26Click` | D | Abre a página `tsLiturgia`. | `bsSkinSpeedButton18.OnClick`, `bsSkinSpeedButton26.OnClick` |
| `bsSkinSpeedButton53Click` | D | Marca todos os itens da liturgia (botão "Marcar Todos"). | `bsSkinSpeedButton53.OnClick` |
| `bsSkinSpeedButton54Click` | D | Desmarca todos os itens da liturgia (botão "Desmarcar Todos"). | `bsSkinSpeedButton54.OnClick` |
| `bsSkinSpeedButton55Click` | D | Inverte os itens marcados da liturgia (botão "Inverter Seleção"). | `bsSkinSpeedButton55.OnClick` |
| `btAddItemLiturgiaClick` | D | Abre o `fmLiturgia` para um item novo. | `btAddItemLiturgia.OnClick` |
| `btApagaLitSelClick` | D | Apaga os itens marcados da liturgia, com confirmação. | `btApagaLitSel.OnClick` |
| `btCopiaLitSelClick` | D | Copia os itens marcados para outros dias, gerando novos ids e levando os arquivos do pacote da Avulsa para uma pasta permanente; grava num único lote. | `btCopiaLitSel.OnClick` |
| `btExportaLiturgiaClick` | D | Repassa para `exportaLiturgiaLlja(diaLiturgiaAberto)`. | `btExportaLiturgia.OnClick` |
| `btImportaLiturgiaClick` | D | Repassa para `importaLiturgiaLlja`. | `btImportaLiturgia.OnClick` |
| `btLitClipBoardClick` | D | Cria itens da liturgia a partir da área de transferência. | `FormKeyUp`; `btLitClipBoard.OnClick` |
| `FormDropFiles` | P | Arquivos arrastados do gerenciador de arquivos para a aba Liturgia (o `WMDropFiles` do Delphi): guarda a lista e abre depois do soltar. | `OnDropFiles` (ligado no `FormCreate`) |
| `AbreArquivosSoltos` | P | Abre um "Adicionar Item" (`fLiturgia`) por arquivo solto, fora do evento de arraste. | `FormDropFiles` (`QueueAsyncCall`) |
| `caminhoAbsolutoItemLiturgia` | D | Caminho absoluto do arquivo de um item, com o critério da reprodução. | `carregaPacoteAvulsa`, `sincronizaAvulsaNoPacote`, `exportaLiturgiaLlja` |
| `caminhoLiturgia` | D | Caminho do arquivo de liturgia no formato antigo (`.ja`). | `garanteUtf8Liturgia`, `seloLiturgia`, `abreIniLiturgia`, `importaArquivoLiturgia` e mais 1 |
| `caminhoLiturgiaJson` | D | Caminho do `liturgia.json` em `dir_dados`. | `leLiturgiaJson`, `gravaLiturgiaJson`, `seloLiturgia`, `importaArquivoLiturgia` e mais 1 |
| `caminhoLljaAvulsa` | D | Pacote guardado da guia Avulsa (`avulsa.llja`). | `pacoteAvulsaAtivo`, `carregaPacoteAvulsa` |
| `carregaItemLiturgia` | D | Monta ou atualiza o painel de um item da liturgia a partir dos modelos (ícone, textos, cor e marca). | `fmLiturgia.btAddClick`, `carregaLiturgia`, `sincronizaAvulsaNoPacote` |
| `carregaLiturgia` | D | Monta a lista de itens do dia, com o alinhamento suspenso até o fim. | `LiturgiaCalendarClick`, `fmTransmitir.Executar` |
| `carregaPacoteAvulsa` | D | Abre um pacote e põe o conteúdo na Avulsa, com janela de progresso nos grandes. | `abreLljaExterno`, `garanteArquivosAvulsa`, `importaLiturgiaLlja` |
| `cbAnotacoesLiturgiaClick` | D | Mostra ou esconde as Anotações e grava. | `cbAnotacoesLiturgia.OnClick` |
| `cbBloqItensClick` | D | Bloqueia a edição da liturgia, grava e remonta o dia. | `cbBloqItens.OnClick` |
| `cbMarcarConcClick` | D | Grava na configuração `[Liturgia] MarcarConcluido`. | `cbMarcarConc.OnClick` |
| `confirmaExportacaoLlja` | D | Mostra numa caixa só tudo que muda na exportação; `QuestionDlg` no lugar do `TTaskDialog`. | `exportaLiturgiaLlja` |
| `converteItemAgendadoParaArquivo` | D | Na exportação, troca o item agendado pelo arquivo da data, pois outro computador não tem o calendário. | `exportaLiturgiaLlja` |
| `CopyComponent` | D | Clona um componente-modelo da liturgia com todas as propriedades publicadas. | `carregaItemLiturgia` |
| `dataDoDiaLiturgia` | D | Data da ocorrência do dia da semana da liturgia; dia que já passou aponta para a próxima semana. | `textoDoItemAgendado`, `lit_modItem_textoClick`, `converteItemAgendadoParaArquivo`, `exportaLiturgiaLlja` |
| `diaLiturgiaAberto` | D | Dia aberto na Liturgia (1 = domingo, 8 = Avulsa). | `pastaInicialSeletorLiturgia`, `liturgiaAvulsaAberta`, `btExportaLiturgiaClick` |
| `encerraSincronizaAvulsa` | D | Atende a sincronização pendente antes de o programa fechar e limpar o `dir_temp`. | `FormDestroy` |
| `exportaArquivoLiturgia` | D | Exporta a liturgia inteira no formato JSON de troca. | `ImpExpClick` |
| `exportaLiturgiaLlja` | D | Exporta um dia como `.llja`: JSON de troca mais os arquivos dos itens. | `btExportaLiturgiaClick` |
| `fluxoDoModelo` | D | Serializa cada componente-modelo da liturgia uma única vez e reaproveita o fluxo. | `CopyComponent` |
| `garanteArquivosAvulsa` | D | Extrai o pacote da Avulsa uma vez por execução, ao abrir a guia. | `carregaLiturgia` |
| `GarantePaineisMenu` | P | Cria os painéis que substituem os dois botões, cujo `TSpeedButton` mostrava um quadrado claro. | `AlinhaAtalhosRibbon` |
| `garanteUtf8Liturgia` | D | Regrava o `.ja` antigo em UTF-8 quando ele não tem BOM e não é UTF-8 válido (ANSI do Delphi). | `carregaLiturgia`, `abreIniLiturgia`, `gravaParamLote` |
| `getClipboard` | D | Copia a área de transferência para a lista interna usada ao colar itens. Arquivos copiados no gerenciador de arquivos chegam como `text/uri-list` (o `CF_HDROP` do Windows) e viram caminhos; sem lista de arquivos, vale o texto. | `FormKeyUp` |
| `gravaLiturgiaJson` | D | Grava a liturgia por temporário e troca, para não deixar arquivo pela metade; invalida o cache antes. | `gravaParamLote`, `carregaPacoteAvulsa` |
| `importaArquivoLiturgia` | D | Importa a liturgia inteira de `.json` ou do `.ja` antigo, com confirmação. Valida o JSON antes de copiar; ao importar `.ja`, o `liturgia.json` existente é renomeado para `.sobreposto.<data>`. | `ImpExpClick` |
| `importaLiturgiaLlja` | D | Importa um `.llja` para a guia Avulsa. | `btImportaLiturgiaClick` |
| `invalidaCacheLiturgia` | D | Descarta o documento em cache; todo caminho de escrita passa por aqui. Só age na thread da interface. | `FormDestroy`, `gravaLiturgiaJson`, `garanteUtf8Liturgia`, `liturgiaParaLeitura` e mais 3 |
| `JuntaIdsLiturgia` | P | Ids de um dia da liturgia no formato `id1;id2;` (os outros itens sumiam ao trocar de dia). | `salvaItensLiturgia`, `btCopiaLitSelClick` |
| `leLiturgiaJson` | D | Lê o `liturgia.json`, ou devolve `nil`; JSON ilegível é posto de lado com outro nome, para não ser tratado como liturgia vazia. | `abreIniLiturgia`, `gravaParamLote` |
| `leTextoDeArquivo` | D | Lê um arquivo como UTF-8 e, se falhar, como CP1252. | `leLiturgiaJson`, `importaArquivoLiturgia` |
| `LiberaComFilhos` | P | Libera o painel **e** os filhos (no LCL os filhos com dono no form sobreviviam e davam "Duplicate name" ao voltar a um dia da liturgia). | `carregaItemLiturgia`, `carregaLiturgia` |
| `limpaDiaAvulsa` | D | Esvazia a guia Avulsa quando não há pacote. | `garanteArquivosAvulsa` |
| `limpaExtracaoAvulsa` | D | Apaga a extração da Avulsa; só age dentro do `dir_temp`. | `carregaPacoteAvulsa` |
| `lit_modItem_bteditClick` | D | Abre o `fmLiturgia` para editar o item. | `lit_modItem_btedit.OnClick` |
| `lit_modItem_checkbClick` | D | Grava a data em que o item foi marcado (ou limpa) e repinta a linha. | `lit_modItem_checkb.OnClick` |
| `lit_modItem_textoClick` | D | Executa um item da liturgia conforme o tipo: cor do bloco, arquivo, música, site ou agendado. Também é chamado pela API v2. | `fmTransmitir.Executar`; `lit_modItem_icomus6.OnClick`, `lit_modItem_icomus4.OnClick` e mais 7 |
| `liturgiaAvulsaAberta` | D | Diz se a guia Avulsa está aberta. | `fmLiturgia.ajustaOpcoesArquivo`, `fmLiturgia.btDiretorioDlgClick`, `fmLiturgia.btAddClick` |
| `LiturgiaCalendarClick` | D | Troca o dia da liturgia: grava as anotações do anterior, prepara a Avulsa se for o caso e remonta a lista. | `cbBloqItensClick`, `abreLljaExterno`, `importaLiturgiaLlja`, `importaArquivoLiturgia`; `lcal_2.OnClick`, `lcal_3.OnClick` e mais 6 |
| `liturgiaParaLeitura` | D | Documento da liturgia em cache, só para leitura (oficial `a4e5e52`); antes cada `lerParam` relia o arquivo inteiro. | `lerParam` |
| `move_MouseDown` | D | Começa a arrastar um item da liturgia. | `lit_modItem_btmove.OnMouseDown`, `lit_modItem_btmove_img.OnMouseDown` |
| `move_MouseMove` | D | Desloca o item arrastado. | `lit_modItem_btmove.OnMouseMove`, `lit_modItem_btmove_img.OnMouseMove` |
| `move_MouseUp` | D | Solta o item, recalcula a ordem e a grava. | `lit_modItem_btmove.OnMouseUp`, `lit_modItem_btmove_img.OnMouseUp` |
| `pacoteAvulsaAtivo` | D | Pacote que a Avulsa mostra: o aberto de fora nesta sessão ou, sem ele, o guardado. | `pedeSincronizaAvulsa`, `encerraSincronizaAvulsa`, `sincronizaAvulsaNoPacote`, `garanteArquivosAvulsa` |
| `PanelColorClick` | D | Escolhe a cor de um item da liturgia e a grava. | `carregaItemLiturgia`; `lit_modItem_bticon.OnClick`, `lit_modItem_bticon_img.OnClick` |
| `pastaArquivosAvulsa` | D | Pasta `arquivos/` do pacote extraído. | `arquivoFixo`, `pastaInicialSeletorLiturgia`, `carregaPacoteAvulsa`, `sincronizaAvulsaNoPacote` |
| `pastaExtracaoAvulsa` | D | Pasta descartável, no `dir_temp`, onde o pacote é extraído. | `limpaExtracaoAvulsa`, `pastaArquivosAvulsa`, `carregaPacoteAvulsa`, `pedeSincronizaAvulsa` e mais 3 |
| `pastaInicialSeletorLiturgia` | D | Na Avulsa, o seletor abre na pasta dos arquivos do pacote. | `fmLiturgia.btArquivoDlgClick` |
| `pastaLiturgiasLlja` | D | Pasta permanente dos pacotes importados, em `dir_dados`; o Delphi usava `config\`, que no Linux pode não ser gravável. | `arquivoFixo`, `caminhoLljaAvulsa` |
| `pedeSincronizaAvulsa` | D | Agenda a regravação do pacote para depois da ação atual, que grava em etapas. | `gravaParamLote`, `apagaParam`, `garanteArquivosAvulsa` |
| `pintaMarcacaoItemLiturgia` | D | Pinta a linha conforme o check, sem gravar nada; separada do clique para a montagem da lista não escrever no disco (oficial `a4e5e52`). | `carregaItemLiturgia`, `lit_modItem_checkbClick` |
| `renomeiaPreservandoTexto` | D | Renomeia um componente sem perder o `Caption`, que o LCL troca quando é igual ao nome. | `fluxoDoModelo`, `CopyComponent` |
| `salvaItensLiturgia` | D | Grava a ordem dos itens do dia num lote único. | `fmLiturgia.btAddClick`, `apagaItemLiturgia`, `move_MouseUp` |
| `Secao` | D | Acrescenta uma seção à mensagem da exportação. | `confirmaExportacaoLlja` |
| `seloLiturgia` | D | Tamanho, data e inode dos dois nomes possíveis da liturgia; detecta alteração externa para descartar o cache. | `liturgiaParaLeitura` |
| `SincronizaAvulsaAsync` | P | Grava a Avulsa no pacote fora do evento que pediu; um pedido ainda pendente ao fechar é atendido por `encerraSincronizaAvulsa` antes de o `dir_temp` ser apagado. | `pedeSincronizaAvulsa` |
| `sincronizaAvulsaNoPacote` | D | Regrava o pacote com o que está na Avulsa: copia arquivos externos para dentro, repõe os ausentes e avisa se falhar. | `carregaPacoteAvulsa`, `SincronizaAvulsaAsync`, `encerraSincronizaAvulsa` |
| `SincronizaBarraAnotacoes` | P | Mostra na barra das Anotações o formato do texto sob o cursor. | `RichEditEnter`, `btfsBoldClick`, `btfsItalicClick`, `btfsStrikeOutClick` e mais 6 |
| `soMarcacao` | D | Diz se o lote só mexe na marca "concluído"; nesse caso o pacote da Avulsa não é regravado. | `gravaParamLote` |
| `tsLiturgiaShow` | D | Abre a Liturgia e carrega o dia atual na primeira vez. | evento OnShow |

## Itens Agendados

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `bsPngImageView11Click` | D | Edita o item agendado selecionado. | `dbctrlItensAgendadosCellClick` |
| `bsPngImageView13Click` | D | Edita a categoria selecionada de Itens Agendados. | `dbctrlCategoriasItensAgendadosCellClick` |
| `bsSkinSpeedButton5Click` | D | Abre a página `tsItensAgendados` (botão "Itens Agendados"). | `bsSkinSpeedButton5.OnClick` |
| `bsSkinSpeedButton8Click` | D | Remove os itens agendados anteriores a hoje, com confirmação (botão "Excluir Itens Passados"). | `bsSkinSpeedButton8.OnClick` |
| `btAddCategoriaAgendadosClick` | D | Cria uma categoria de Itens Agendados e abre a edição. | `bsPngImageView13Click`, `dbctrlCategoriasItensAgendadosCellClick`, `categoriasItensAgendadosClick`; `btAddCategoriaAgendados.OnClick` |
| `categoriasItensAgendadosClick` | D | Filtra os itens pela categoria selecionada; sem categoria, abre a criação. | `dbctrlCategoriasItensAgendadosCellClick`, `btAddCategoriaAgendadosClick`; `bsSkinDBText8.OnClick` |
| `cbRemoveItensAgendadosClick` | D | Grava na configuração `[Itens Agendados] RemovePassados`. | `cbRemoveItensAgendados.OnClick` |
| `CliqueNoLapis` | P | Clique na coluna do lápis edita; no resto da linha, executa. | `dbctrlCategoriasItensAgendadosCellClick`, `dbctrlItensAgendadosCellClick` |
| `CompactaAgendaAsync` | P | Compacta os cabeçalhos quando os widgets do Qt já existem. | `categoriasItensAgendadosClick`, `Panel36Resize` |
| `CompactaCabecalhoCalendario` | P | Reduz o cabeçalho do calendário do Qt a 20 px. | `CompactaAgendaAsync` |
| `CriaCalendariosAgenda` | P | Coluna escura com os meses empilhados (medidas do Delphi). | `FormCreate` |
| `dbctrlAgendadosDrawColumnCell` | P | Desenha cada linha de Itens Agendados como o painel do Delphi, com data e lápis. | `dbctrlCategoriasItensAgendados.OnDrawColumnCell`, `dbctrlItensAgendados.OnDrawColumnCell` |
| `dbctrlCategoriasItensAgendadosCellClick` | P | Seleciona a categoria, edita pelo lápis ou cria a primeira. | `dbctrlCategoriasItensAgendados.OnCellClick` |
| `dbctrlItensAgendadosCellClick` | P | Abre o item, edita pelo lápis ou cria o primeiro. | `dbctrlItensAgendados.OnCellClick` |
| `HojeAgendaClick` | P | Volta os calendários ao mês atual. | `CriaCalendariosAgenda` |
| `itensAgendadosClick` | D | Abre o arquivo do item agendado selecionado; data sem item abre o editor. | `dbctrlItensAgendadosCellClick` |
| `MonthCalendar1DblClick` | D | Cria ou edita o item agendado da data clicada. | `bsPngImageView11Click`, `itensAgendadosClick`, `dbctrlItensAgendadosCellClick`, `CriaCalendariosAgenda`; `MonthCalendar1.OnDblClick` |
| `refreshCalendar` | D | Corpo vazio; mantido porque o evento ou a interface o exige. | `categoriasItensAgendadosClick`, `MonthCalendar1DblClick` |
| `removeItensAgendadosPassados` | D | Apaga os itens com data anterior a hoje; compara data a data, porque o `TBufDataset` não aceita o filtro que o Delphi usava. | `tsItensAgendadosShow`, `bsSkinSpeedButton8Click` |
| `textoDoItemAgendado` | D | Subtítulo do item agendado: o arquivo que a data do dia resolve; o XML é lido uma vez por montagem da lista. | `carregaItemLiturgia` |
| `tsItensAgendadosShow` | D | Abre Itens Agendados: carrega categorias e itens dos XML na primeira vez e remove os passados se a opção estiver ligada. | evento OnShow |

## Texto Interativo, Anotações e Painel Dinâmico

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Baixa` | P | Marca ou desmarca um botão da barra. | `SincronizaBarraAnotacoes` |
| `bsSkinSpeedButton27Click` | D | Abre a página `tsPainelD` (botão "Texto Dinâmico"). | `bsSkinSpeedButton27.OnClick` |
| `bsSkinSpeedButton31Click` | D | Abre a página `tsTextoInterativo` (botão "Texto Interativo"). | `bsSkinSpeedButton31.OnClick` |
| `bsSkinSpeedButton38Click` | D | Importa `.rtf` ou `.txt` para o Texto Interativo (botão "Importar Texto"). | `bsSkinSpeedButton38.OnClick` |
| `bsSkinSpeedButton39Click` | D | Recorta o texto selecionado (botão "Recortar"). | `bsSkinSpeedButton39.OnClick` |
| `bsSkinSpeedButton41Click` | D | Copia o texto selecionado (botão "Copiar"). | `bsSkinSpeedButton41.OnClick` |
| `bsSkinSpeedButton42Click` | D | Cola no editor (botão "Colar"). | `bsSkinSpeedButton42.OnClick` |
| `bsSkinSpeedButton43Click` | D | Exporta o Texto Interativo em RTF; antes saía texto puro com extensão `.rtf` (botão "Exportar Texto"). | `bsSkinSpeedButton43.OnClick` |
| `bsSkinSpeedButton44Click` | D | Remove a formatação do trecho (botão "Limpar Formatação"). | `bsSkinSpeedButton44.OnClick`, `bsSkinSpeedButton34.OnClick` |
| `bsSkinSpeedButton45Click` | D | Apaga todo o texto, com confirmação (botão "Limpar"). | `bsSkinSpeedButton45.OnClick`, `bsSkinSpeedButton47.OnClick` |
| `btExibeTxtPainelDClick` | D | Mostra o texto do Painel Dinâmico na prévia e na projeção. | `mmPainelDKeyPress`; `btExibeTxtPainelD.OnClick` |
| `btfsBoldClick` | D | Alterna negrito na seleção. | `btfsBold0.OnClick`, `btfsBold1.OnClick` |
| `btfsItalicClick` | D | Alterna itálico na seleção. | `btfsItalic0.OnClick`, `btfsItalic1.OnClick` |
| `btfsStrikeOutClick` | D | Alterna riscado na seleção. | `btfsStrikeOut0.OnClick`, `btfsStrikeOut1.OnClick` |
| `btfsUnderlineClick` | D | Alterna sublinhado na seleção. | `btfsUnderline0.OnClick`, `btfsUnderline1.OnClick` |
| `bttaCenterClick` | D | Centraliza. | `bttaCenter0.OnClick`, `bttaCenter1.OnClick` |
| `bttaLeftJustifyClick` | D | Alinha à esquerda. | `bttaLeftJustify0.OnClick`, `bttaLeftJustify1.OnClick` |
| `bttaRightJustifyClick` | D | Alinha à direita. | `bttaRightJustify0.OnClick`, `bttaRightJustify1.OnClick` |
| `cbColorFTxtIChangeColor` | D | Aplica a cor de fundo ao Texto Interativo e à projeção. | `cbColorFTxtI0.OnChangeColor` |
| `cbColorRTxtIChangeColor` | D | Aplica o realce ao trecho selecionado. | `cbColorRTxtI0.OnChangeColor`, `cbColorRTxtI1.OnChangeColor` |
| `cbColorTxtIChangeColor` | D | Aplica a cor da fonte ao trecho selecionado. | `cbColorTxtI0.OnChangeColor`, `cbColorTxtI1.OnChangeColor` |
| `defineFonteCombo` | P | Enche o combo com `Screen.Fonts` e seleciona a fonte salva (o `TbsSkinFontComboBox` fazia isso sozinho). | `carregaConfiguracoes` |
| `fcTxtIChange` | D | Aplica a fonte ao trecho selecionado, exceto quando a barra é que está sendo sincronizada. | `fcTxtI0.OnChange`, `fcTxtI1.OnChange` |
| `mmPainelDKeyPress` | D | Enter exibe o texto do Painel Dinâmico; Ctrl+Enter quebra a linha. | `mmPainelD.OnKeyPress` |
| `RE_SetSelBgColor` | D | Realce do texto no `TMemo` comum; fora do Windows não há realce no `TMemo` puro (só na reserva sem `QTextEdit`). Com editor rico vale o `TRAplicaRealce`. | `cbColorRTxtIChangeColor`, `bsSkinSpeedButton44Click` |
| `RichEdit1Exit` | D | Grava as Anotações do dia só quando mudaram; gravar sempre criava um arquivo vazio por dia. | `FormClose`, `FormDestroy`, `LiturgiaCalendarClick`; `RichEdit1.OnExit` |
| `RichEdit1KeyUp` | P | Atualiza a barra de formatação e trata os atalhos depois da tecla. | `RichEdit0.OnKeyUp`, `RichEdit1.OnKeyUp` |
| `RichEdit1MouseUp` | P | Atualiza a barra de formatação depois do clique. | `RichEdit0.OnMouseUp`, `RichEdit1.OnMouseUp` |
| `RichEditChange` | D | Marca que o texto mudou e atualiza a projeção do Texto Interativo; Anotações não são projetadas. | `RichEdit0.OnChange`, `RichEdit1.OnChange` |
| `RichEditEnter` | D | Torna o texto ativo o alvo da barra de formatação e sincroniza os botões. | `RichEditChange`, `RichEditKeyDown`, `RichEdit1KeyUp`, `RichEdit1MouseUp` e mais 4; `RichEdit0.OnEnter`, `RichEdit1.OnEnter` |
| `RichEditKeyDown` | D | Atalhos de formatação que o `QTextEdit` não tem: Ctrl+B/I/U, Ctrl+Y (refazer) e Ctrl+L/E/R/J. | `RichEdit0.OnKeyDown`, `RichEdit1.OnKeyDown` |
| `RichEditMouseDown` | D | Sincroniza a barra de formatação ao clicar no texto. | `RichEdit0.OnMouseDown`, `RichEdit1.OnMouseDown` |
| `seTxtITamanhoChange` | D | Aplica o tamanho da fonte ao trecho selecionado. | `seTxtITamanho0.OnChange`, `seTxtITamanho1.OnChange` |
| `tsPainelDShow` | D | Abre o Painel Dinâmico e carrega as configurações na primeira vez. | evento OnShow |
| `tsTextoInterativoShow` | D | Abre o Texto Interativo e instala o editor rico na primeira vez. | evento OnShow |
| `TxtIComboCloseUp` | P | Devolve o foco ao editor depois de escolher na lista de fonte ou tamanho. | `fcTxtI0.OnCloseUp`, `seTxtITamanho0.OnCloseUp` e mais 2 |
| `TxtIComboKeyDown` | P | Enter no combo devolve o foco ao editor. | `fcTxtI0.OnKeyDown`, `seTxtITamanho0.OnKeyDown` e mais 2 |
| `VoltaFocoEditorRico` | P | Põe o foco no editor indicado, pela fila. | `TxtIComboCloseUp`, `TxtIComboKeyDown` |

## Sorteio

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AjustaNomesSorteio` | P | Reposiciona "Adicionar Nomes" quando a fonte do Qt aumenta o grupo. | `RegistraLinhasRibbon`, `LinhasResize` |
| `bsSkinButton3Click` | D | Marca todos os itens do sorteio como sorteados (botão "Selecionar Todos"). | `bsSkinButton3.OnClick` |
| `bsSkinButton4Click` | D | Desmarca todos os itens do sorteio (botão "Desmarcar Todos"). | `bsSkinButton4.OnClick` |
| `bsSkinButton5Click` | D | Apaga do sorteio os itens marcados (botão "Apagar Selecionados"). | `bsSkinButton5.OnClick` |
| `bsSkinButton6Click` | D | Inverte os itens marcados do sorteio (botão "Inverter Seleção"). | `bsSkinButton6.OnClick` |
| `bsSkinButton9Click` | D | Apaga a lista de últimos sorteados, na tela e na projeção (botão "Apagar Histórico"). | `bsSkinButton9.OnClick` |
| `bsSkinSpeedButton30Click` | D | Abre a página `tsSorteio`. | `bsSkinSpeedButton30.OnClick` |
| `btAddSorteioClick` | D | Adiciona um número ou intervalo ao sorteio. | `opSort_IniKeyUp`, `btSortearClick`, `fmTransmitir.Executar`; `btAddSorteio.OnClick` |
| `btAddSorteioNMClick` | D | Adiciona um nome ao sorteio, cortado por `UTF8Copy` para não partir uma letra acentuada. | `opSort_NmKeyUp`, `btImpSorteioNMClick`, `fmTransmitir.Executar`; `btAddSorteioNM.OnClick` |
| `btImpSorteioNMClick` | D | Importa nomes de um arquivo de texto, um por linha. | `btImpSorteioNM.OnClick` |
| `btLimpaSorteioClick` | D | Reinicia o sorteio: devolve todos os itens ao bolo, com confirmação. | `btLimpaSorteio.OnClick` |
| `btLimpaSorteioLimpaClick` | D | Apaga todos os itens do sorteio, com confirmação. | `btLimpaSorteioLimpa.OnClick` |
| `btLimpaSorteioReiniciaClick` | D | Limpa só o resultado exibido. | `FormKeyUp`; `btLimpaSorteioReinicia.OnClick` |
| `btSortearClick` | D | Sorteia um item do bolo, com animação. | `FormKeyUp`, `fmTransmitir.Executar`; `btSortear.OnClick` |
| `ckSorteioExpClick` | D | Grava quais listas aparecem na projeção do Sorteio. | `ckSorteioExp.OnClick` |
| `lbSorteioItemCheckClick` | D | Move o item entre disponíveis e sorteados. | `bsSkinButton3Click`, `bsSkinButton4Click`, `bsSkinButton6Click`, `btLimpaSorteioClick` e mais 1 |
| `opSort_IniKeyUp` | D | Enter adiciona o intervalo de números. | `opSort_Ini.OnKeyUp`, `opSort_Fin.OnKeyUp` |
| `opSort_NmKeyUp` | D | Enter adiciona o nome ao sorteio. | `opSort_Nm.OnKeyUp` |
| `opSortKeyPress` | D | Aceita só dígitos no intervalo do sorteio. | `opSort_Ini.OnKeyPress`, `opSort_Fin.OnKeyPress` |
| `seSorteioTempoChange` | D | Repassa para `gravaParam('Sorteio', 'TempoAnimacao', FloatToStr(seSorteioTempo.Value))`. | `seSorteioTempo.OnChange` |
| `SorteioContador` | D | Atualiza os totais de disponíveis e sorteados. | `dmComponentes.tmrSortearTimer`, `bsSkinButton3Click`, `bsSkinButton4Click`, `bsSkinButton5Click` e mais 6 |
| `tsSorteioShow` | D | Abre o Sorteio e carrega itens e configurações na primeira vez. | evento OnShow |

## Cronômetro, Crono Culto e Relógio

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `audioESTocando` | D | Diz se o áudio da Escola Sabatina está tocando; canal inválido conta como parado. | `dmComponentes.tmrMediaPlayerTimer` |
| `bsAddTClick` | D | Soma ou subtrai minutos na contagem do Crono Culto. | `FormKeyUp`; `bsAddT1.OnClick`, `bsAddT5.OnClick` e mais 4 |
| `bsSkinButton13Click` | D | Apaga os tempos gravados do Cronômetro, na tela e na projeção (botão "Apagar Histórico"). | `bsSkinButton13.OnClick` |
| `bsSkinSpeedButton25Click` | D | Abre a página `tsCronoCulto` (botão "Cronômetro de Culto"). | `bsSkinSpeedButton25.OnClick` |
| `bsSkinSpeedButton29Click` | D | Abre a página `tsCronometro` (botão "Cronômetro"). | `bsSkinSpeedButton29.OnClick` |
| `bsSkinSpeedButton50Click` | D | Abre a página `tsRelogio` (botão "Relógio"). | `bsSkinSpeedButton50.OnClick` |
| `btAnotTempoClick` | D | Anota o tempo atual na lista do Cronômetro. | `fmTransmitir.Executar`; `btAnotTempo.OnClick` |
| `btIniciarCronoClick` | D | Inicia ou pausa o Cronômetro. | `FormKeyUp`, `fmTransmitir.Executar`; `btIniciarCrono.OnClick` |
| `btLigarClick` | D | Inicia ou para a contagem do Crono Culto, por horário ou por duração. | `btLigar.OnClick` |
| `btOuvirClick` | D | Toca ou para o áudio da Escola Sabatina; se o BASS falhar, abre no player externo. | `btLigarClick`, `escSBTempo`; `btOuvir.OnClick` |
| `btZerarCronoClick` | D | Zera o Cronômetro na direção escolhida, na tela e na projeção. | `dmComponentes.tmrCronoTimer`, `FormKeyUp`, `txtDecrChange`, `rbDirecaoClick` e mais 1; `btZerarCrono.OnClick` |
| `carregaComboFormatoTempo` | D | Seleciona no combo o formato gravado, incluindo-o se não existir. | `carregaConfiguracoes` |
| `cbCronoElClick` | D | Liga a lista de tempos gravados na projeção do Cronômetro e grava. | `cbCronoEl.OnClick` |
| `cbEscSBRelogioFuncClick` | D | Grava na configuração `[Escola Sabatina] RelogioSempreAtivo`. | `cbEscSBRelogioFunc.OnClick` |
| `cbEscSBZerarTempoClick` | D | Grava na configuração `[Escola Sabatina] DesligarZerarTempo`. | `cbEscSBZerarTempo.OnClick` |
| `cbFormatoChange` | D | Grava o formato de data ou hora conforme o combo alterado. | `cbFormatoHora.OnChange`, `cbFormatoTempoCrono.OnChange` e mais 2 |
| `cbMusicaChange` | D | Para o áudio e troca a música de abertura da Escola Sabatina. | `cbMusica.OnChange` |
| `cbRelogioAlinhamentoChange` | D | Grava o alinhamento do texto da tela indicada pela `Tag` e recarrega. | `cbSorteioAlinhamento.OnChange`, `cbCronometroAlinhamento.OnChange` e mais 2 |
| `cgEscSBAudioClick` | D | Grava na configuração `[Escola Sabatina] Abertura`, `[Escola Sabatina] 5 min.`, `[Escola Sabatina] 1 min.`. | `cgEscSBAudio.OnClick` |
| `escSBTempo` | D | Recalcula a contagem do Crono Culto, com as cores de alerta, na tela e na projeção. | `dmComponentes.tmrRelogioTimer` |
| `Fmt` | P | Formata segundos como `mm:ss` ou `hh:mm:ss`. | `AtualizaTempoPlayer` |
| `meESDuracaoChange` | D | Repassa para `gravaParam('Escola Sabatina', 'Duracao', meESDuracao.Text)`. | `meESDuracao.OnChange` |
| `meESHoraChange` | D | Repassa para `gravaParam('Escola Sabatina', 'Hora', meESHora.Text)`. | `meESHora.OnChange` |
| `meESHoraExit` | D | Completa e valida a hora do Crono Culto antes de gravar. | `meESHora.OnExit` |
| `opcCronoCTempoClick` | D | Alterna entre hora marcada e duração no Crono Culto e grava. | `carregaConfiguracoes`; `opcCronoCTempo.OnClick` |
| `paraAudioES` | D | Para e libera o áudio da Escola Sabatina. | `dmComponentes.tmrMediaPlayerTimer`, `cbMusicaChange`, `tocaAudioES`, `btOuvirClick` e mais 3 |
| `rbDirecaoClick` | D | Alterna contagem crescente ou decrescente, zera e grava. | `carregaConfiguracoes`; `rbDirecao.OnClick` |
| `selMusica` | D | Escolhe o MP3 da Escola Sabatina conforme o combo (abertura, 5 minutos ou 1 minuto). | `cbMusicaChange`, `btOuvirClick`, `btLigarClick`, `escSBTempo` |
| `tocaAudioES` | D | Toca pelo BASS o áudio da Escola Sabatina; devolve `False` se não conseguir. | `btOuvirClick` |
| `tsCronoCultoShow` | D | Abre o Crono Culto e carrega as configurações na primeira vez. | evento OnShow |
| `tsCronometroShow` | D | Abre o Cronômetro e carrega as configurações na primeira vez. | evento OnShow |
| `tsRelogioShow` | D | Abre o Relógio e carrega as configurações na primeira vez. | evento OnShow |
| `txtDecrChange` | D | Zera o cronômetro ao mudar o tempo da contagem regressiva, exceto durante a carga das configurações. | `txtDecr.OnChange` |
| `txtDecrExit` | D | Completa e valida o tempo da contagem regressiva antes de gravar. | `btIniciarCronoClick`; `txtDecr.OnExit` |

## Aparência, tema e layout

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AjustaLarguraVersao` | P | Largura do combo pelo nome da versão com a fonte do Qt. | `carregaBiblia` |
| `ajustaTexto` | D | Dimensiona texto e referência da Bíblia ou Busca Bíblica, na prévia e na projeção. | `fmIniciando.Arranca`, `carregaConfiguracoes`, `cbBibliaHistoricoClick`, `pnlFormatClose` e mais 7 |
| `AjustaTextosCortados` | P | Caixas de marcar, botões estreitos e `rbDirecao` com a largura do texto real. | `FormCreate` |
| `AplicaGradesDelphi` | P | Aplica `uGradeDelphi` às 19 faixas do ribbon que não cabiam (especificações do `fmMenu.dfm`). | `FormCreate` |
| `AplicaTema` | P | Aplica um dos sete temas de cor (`TEMAS_DELPHI`) à barra, ao ribbon, ao menu e às páginas. | `fmIniciando.Arranca`, `cbLayoutChange` |
| `AplicaTemaPagina` | P | Aplica as cores do tema à página aberta do menu. | `AplicaTema` |
| `btFormatClick` | D | Abre ou fecha o painel "Formatar…" da tela indicada pela `Tag`; pede a senha se a formatação estiver bloqueada. | `btFormatBibliaB.OnClick`, `btFormatBiblia.OnClick` e mais 5 |
| `btOpcResetClick` | D | Restaura a formatação padrão da tela indicada pela `Tag`, respeitando a senha de formatação. | `bsSkinSpeedButton19.OnClick`, `sButton7.OnClick` e mais 5 |
| `btRestaurarCapaProgramaClick` | D | Restaura imagem, cor e alinhamento padrão da capa, com confirmação. | `btRestaurarCapaPrograma.OnClick` |
| `carregaConfiguracoes` | D | Aplica à tela pedida tudo que está gravado (fontes, cores, imagens, formatos, monitor) e atualiza a projeção. | `tsSorteioShow`, `tsTextoInterativoShow`, `tsCronometroShow`, `tsCronoCultoShow` e mais 12 |
| `cbAlinhamentoCapaProgramaChange` | D | Alterna entre esticar e centralizar a capa e grava. | `cbAlinhamentoCapaPrograma.OnChange` |
| `cbLayoutChange` | D | Grava e aplica o tema (cinco claros e dois escuros). | `cbLayout.OnChange` |
| `cbPosicaoFundoClick` | D | Grava a posição da imagem de fundo da tela indicada pela `Tag` e recarrega. | `cbBibliaPosicaoFundo.OnClick`, `cbBibliabPosicaoFundo.OnClick` e mais 5 |
| `CbTemaChange` | P | Grava o tema escolhido e oferece reiniciar; avisa se o Kvantum não está instalado. | `CriaOpcaoTema` |
| `ckFundoTransparenteClick` | D | Liga o fundo transparente da letra e esconde as opções de imagem. | `ckFundoTransparente.OnClick` |
| `Clareia` | P | Mistura a cor com branco. | `Paint` |
| `CliqueSetaVoltar` | P | Repassa o clique ao botão de voltar. | `GarantePaineisMenu` |
| `ColorToHtml` | D | Cor no formato `#RRGGBB`. | `ExportarMusica`, `copiaSlidesParaArquivo` |
| `ContrasteComFundo` | P | Preto ou branco, conforme o fundo. | `AplicaCorAppMenuItem`, `AplicaTemaJanela` |
| `corCapaProgramaChangeColor` | D | Aplica e grava a cor de fundo da capa do programa. | `corCapaPrograma.OnChangeColor` |
| `CorOu` | P | `StringToColor` tolerante (vazio ou inválido → padrão). | `corCampoBusca`, `pnlfmSubTituloRibMouseLeave`, `pnlfmSubTituloRibMouseMove`, `focoAplicacao` e mais 1 |
| `corTextoRepetidoChangeColor` | D | Grava `[Musicas] Cor Texto Repetido`. | `corTextoRepetido.OnChangeColor` |
| `CriaOpcaoTema` | P | Cria em Opções a escolha entre o tema padrão e o Kvantum. | `FormCreate` |
| `csOpcCorChange` | D | Grava a cor (texto, fundo ou secundária) da tela indicada pela `Tag` e recarrega. | `csBibliaCor2.OnChangeColor`, `csBibliaCor.OnChangeColor` e mais 16 |
| `Duas` | P | Aplica a um painel a grade de duas células em 60%/40%. | `AjustaPaineisFormatar` |
| `fcOpcFonteChange` | D | Grava a fonte da tela indicada pela `Tag` e recarrega. | `fcBibliaFonte.OnChange`, `fcBibliabFonte.OnChange` e mais 5 |
| `FonteExiste` | D | Diz se a fonte está em `Screen.Fonts`. | `usaFontes` |
| `gpSobreResize` | P | Mantém as colunas da página Sobre com metade da largura. | `AjustaPaginaSobre` |
| `GradeLisa` | P | Grade como a da Localizar Músicas: sem borda, plana, título liso em Tahoma 9 sem divisória preta. | `LigaGradeLista` |
| `LigaGradeLista` | P | Listas de músicas e hinos: `GradeLisa`, realce cinza sempre visível (`DBGrid2PrepareCanvas`) e roda do mouse (`GradeListaRoda`). | `CriaBarraLetras` (`DBGrid2`), `CriaAbasConteudo` (`DBGrid1`, `DBGrid1N`, `DBGrid4`) |
| `GridPanel23Resize` | P | Divide a largura entre os dias da liturgia e a Avulsa. | `GridPanel23.OnResize` |
| `GridPanel7Resize` | P | Posiciona as listas e botões de ativar e desativar álbuns. | `GridPanel7.OnResize` |
| `GridPanel84Resize` | P | Encaixa Nome e Link dos Vídeos Personalizados na altura do painel. | `GridPanel84.OnResize`, `txtUrlVideoOn3.OnResize` e mais 1 |
| `HtmlToColor` | D | Cor `#RRGGBB` no formato do Pascal. | `copiaArquivoParaSlides` |
| `imgCapaProgramaEnter` | D | Mostra o caminho completo durante a edição. | `imgCapaPrograma.OnEnter` |
| `imgCapaProgramaExit` | D | Carrega a capa escolhida, valida a imagem e grava o caminho. | `imgCapaPrograma.OnExit` |
| `Liga` | P | Liga o `LinhasResize` a um controle que ainda não tem `OnResize`. | `RegistraLinhas` |
| `LinhasResize` | P | Reorganiza só o painel que mudou de tamanho. | `Liga`, `RegistraLinhas` |
| `Lumi` | P | Luminância aproximada de uma cor (0 a 255). | `ContrasteComFundo`, `PintaBarra`, `DBGrid2PrepareCanvas`, `CorContornoAba` e mais 3 |
| `Maior` | P | Maior altura entre os controles da linha. | `OrganizaLinhas` |
| `MisturaCor` | P | Cor `a` com `p`% da cor `b`; base dos realces do mouse. | `fmEditorSlides.FormCreate`, `Seta`, `PintaBarra`, `CorBotaoMenu` e mais 1 |
| `OrganizaLinhas` | P | Centra as duas linhas no painel e, se não couberem, encolhe os botões da segunda. | `RegistraLinhas`, `OrganizaLinhasAsync`, `LinhasResize` |
| `OrganizaLinhasAsync` | P | Reorganiza todos os painéis registrados, uma vez por pedido. | `AbaLinhasShow` |
| `Panel36Resize` | P | Divide a altura entre os meses e o rodapé "Hoje:". | `CriaCalendariosAgenda`, `CompactaAgendaAsync`, `HojeAgendaClick` |
| `PintaSetaVoltar` | P | Desenha a seta de voltar, com realce. | `GarantePaineisMenu` |
| `pnlFormatClose` | D | Fecha o painel "Formatar…" da tela indicada pela `Tag` e refaz o texto. | `pnlFormatBiblia.OnFechar`, `pnlFormatBibliaB.OnFechar` e mais 5 |
| `pnlTitFormPaint` | P | Desenha o título centralizado na janela, sem passar por cima dos botões. | `pnlTitForm.OnPaint` |
| `pnlTitFormResize` | P | Repinta o título na nova largura. | `pnlTitForm.OnResize` |
| `posicaoFundoClick` | D | Grava a posição da imagem de fundo das músicas. | `posicaoFundo.OnClick` |
| `AlturaLinhaOpcoes` | P | Muda a altura de uma linha das Opções e, com a página rolada, põe cada linha no Qt em Top lógico menos a rolagem (o `SetBounds` do Qt6 desconta a barra do Qt, que fica em 0 no `TScrollBox`). | `ckMusicaRetornoClick`, `ckSlideTxtFormatPersoClick`, `ckSlideImgFormatPersoClick`, `posicaoFundoResize` |
| `DivisoriaOpcoesPaint` | P | Divisórias das Opções (os `TbsRibbonDivider` do Delphi): tracejada entre as seções, traço vertical entre os campos de uma linha. | 16 `TPaintBox.OnPaint` das Opções |
| `posicaoFundoResize` | P | `OnResize` da caixa Posição: enfileira `AjustaLinhaFundoAsync` (fora do realinhamento, uma vez só). | `FormCreate` |
| `AjustaLinhaFundoAsync` | P | Chamada enfileirada: limpa a marca da fila e chama `AjustaLinhaFundo`. | `posicaoFundoResize` |
| `AjustaLinhaFundo` | P | Dá à linha "Fundo personalizado" a altura final de uma vez: 48 px, ou mais se a caixa Posição do estilo for mais alta (Breeze). | `ckSlideImgFormatPersoClick`, `AjustaLinhaFundoAsync` |
| `Posiciona` | P | Centraliza os controles na altura da linha. | `OrganizaLinhas` |
| `ReaplicaCoresFixas` | P | Reaplica as cores fixas, que o Qt troca pela paleta do sistema, guardando as originais. | `bsAppMenu1ChangePage`, `AplicaTemaPagina` |
| `RegistraLinhas` | P | Registra um painel de duas linhas para ter o layout refeito pela altura real dos campos. | `RegistraLinhasRibbon` |
| `seOpcTamanhoChange` | D | Grava o tamanho da fonte da tela indicada pela `Tag` e recarrega. | `seBibliaTamanho2.OnChange`, `seBibliaTamanho.OnChange` e mais 8 |
| `Seta` | P | Triângulo da lista suspensa do botão de cor, em três linhas. | `PintaBarra` |
| `seTamanhoTextoAuxChange` | D | Repassa para `gravaParam('Musicas', 'Tamanho Texto Aux', TComboBox(Sender).Text)`. | `seTamanhoTextoAux.OnChange` |
| `seTamanhoTextoChange` | D | Repassa para `gravaParam('Musicas', 'Tamanho Texto', TComboBox(Sender).Text)`. | `seTamanhoTexto.OnChange` |
| `seTamanhoTextoRetornoChange` | D | Repassa para `gravaParam('Musicas', 'Tamanho Texto Retorno', TComboBox(Sender).Text)`. | `seTamanhoTextoRetorno.OnChange` |
| `TBotaoJanela.Paint` | P | Desenha o botão da janela com realce; o de fechar fica vermelho. | LCL/FPC (redefinição de método herdado) |
| `TCardAlbum.CarregaCapa` | P | Carrega a capa e diz se conseguiu; imagem ausente ou inválida deixa o cartão sem capa. Guarda o caminho em `ArquivoCapa`. | `fExibeColetaneas`, `fExibeColetaneasPerso` |
| `TCardAlbum.Paint` | P | Desenha o cartão do álbum. | LCL/FPC (redefinição de método herdado) |
| `TfmColorButton.Click` | P | Abre o seletor de cor e avisa pelo `OnChangeColor`. | LCL/FPC (redefinição de método herdado) |
| `TfmColorButton.Paint` | P | Desenha o botão e a faixa com a cor atual, como o `TbsSkinColorButton`. | LCL/FPC (redefinição de método herdado) |
| `TfmColorButton.SetColorValue` | P | Guarda a cor e redesenha o botão. | propriedade `ColorValue` |
| `TimerContrasteTick` | P | Confere o contraste da janela principal e da ativa. | `FormCreate` |
| `usaFontes` | D | Registra ou remove a fonte própria do programa; no Linux o registro é feito pela `fmFontes`. | `fmIniciando.Arranca`, `FormDestroy` |
| `Valor` | P | Lê uma cor da definição do tema, com valor padrão. | `AplicaTema` |

## Configuração, arquivos, rede e sistema

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abrirArquivo` | D | Decide como abrir um arquivo pela extensão: `.slja`/`.lja`/`.llja` pelo `processaArquivo`, áudio e vídeo pelo player interno (se ligado) e o resto pelo programa padrão do sistema. | `fmListaMusica.CliqueItem`, `fmLiturgia.btTestarLinkClick`, `abreArquivoMusica`, `playerBass` e mais 14 |
| `AbrirnoNavegador1Click` | D | Abre no navegador o vídeo selecionado em Vídeos Personalizados. | `btVidOnlPAbrirNaveg.OnClick`, `AbrirnoNavegador1.OnClick` |
| `AddParam` | D | Acrescenta um parâmetro ao lote da cópia. | `btCopiaLitSelClick` |
| `AnexarTextoUtf8` | P | `TFile.AppendAllText`. | `gravaLog` |
| `apagaParam` | D | Apaga uma chave ou a seção inteira de um arquivo de configuração. | `btRestaurarCapaProgramaClick`, `apagaItemLiturgia`, `bsSkinButton2Click`, `bsSkinButton47Click` e mais 5 |
| `apagaPastaInteira` | P | `TDirectory.Delete` recursivo. | `limpaExtracaoAvulsa` |
| `arquivoCodificado` | D | Lê um texto detectando UTF-8 ou ANSI, para importações. | `fmEditorSlides.ImportaTexto`, `btImpSorteioNMClick` |
| `arquivoFixo` | P | Dá cópia permanente ao arquivo de um item da Avulsa copiado para outro dia (o original está no `dir_temp`). | `btCopiaLitSelClick` |
| `arquivosDaPasta` | P | `TDirectory.GetFiles` (só arquivos). | `carregaPacoteAvulsa`, `sincronizaAvulsaNoPacote` |
| `bancoTemColunaDownload` | D | Verifica por consulta se `ARQUIVOS_SISTEMA` tem `URL_DOWNLOAD`; o Delphi usava `GetFieldNames` do ADO. | `verVersao` |
| `bsSkinButton36Click` | D | Abre a verificação de arquivos em excesso (botão "Iniciar Verificação"). | `fmIniciando.Arranca`; `bsSkinButton36.OnClick` |
| `bsSkinButton38Click` | D | Abre a verificação de arquivos em falta (botão "Iniciar Verificação"). | `bsSkinButton38.OnClick` |
| `btOpcFileNameEditEnter` | D | Mostra o caminho completo da imagem durante a edição. | `tsBibliaImagem.OnEnter`, `tsBibliabImagem.OnEnter` e mais 5 |
| `btOpcFileNameEditExit` | D | Grava a imagem de fundo da tela correspondente ao campo e recarrega. | `tsBibliaImagem.OnExit`, `tsBibliabImagem.OnExit` e mais 5 |
| `carregaParams` | D | Baixa uma vez por dia os parâmetros da web (versão, endereços, textos) e guarda em `configweb.ja`; sem internet usa essa cópia. | `fmIniciando.Arranca`, `abreVideoOn`, `atualiza_coletaneas_web`, `bsAppMenu1Items7Click` |
| `diretorio` | D | Remove barras duplicadas do caminho. | `openDialog`, `saveDialog`, `itensAgendadosClick` |
| `DownloadArquivo` | D | Baixa uma URL para arquivo pelo Indy; falha vai para o log. | `fmNovaVersao.Timer1Timer` |
| `EntraCampoArquivo` | P | Chama o `OnEnter` do campo antes do seletor, porque o botão do LCL não recebe foco. | `inputOpenDialog`, `inputOpenPictureDialog` |
| `EsvaziaDataset` | P | `EmptyDataSet` do `TClientDataSet`: fecha e reabre o `TBufDataset`. | `Button1Click`, `carrega_monitores`, `ExcluirTodas1Click` |
| `FileSize` | D | Tamanho do arquivo, ou -1. | `fmAtualiza.baixaArquivo`, `bsSkinButton21Click`, `arquivoFixo` |
| `ForceDirectoriesRecursive` | D | Cria a pasta do arquivo quando ela não existe. | `SaveBase64ImageToFile` |
| `GetComputerNameFunc` | D | Nome do computador pelo ambiente, no lugar da API do Windows. | `fmIniciando.Arranca`, `carregaParams` |
| `GetIP` | D | Endereço IP local. | `fmIniciando.Arranca`, `fmTransmitir.btIPRedeClick`, `fmTransmitir.btServidorClick` |
| `gravaLog` | D | Acrescenta uma linha ao `louvorja.log` e ao painel do desenvolvedor; a cada 100 chamadas confere o tamanho e corta as linhas antigas. | `LouvorJA.OnException`, `fmAtualiza.bancoTemUrlDownload`, `fmAtualiza.http_baixa`, `fmAtualiza.baixaArquivo` e mais 28 |
| `gravaParam` | D | Grava um parâmetro; é um lote de um item. | `dmComponentes.tmrVersaoTimer`, `fmIniciando.Arranca`, `sbAlinhMusicaChange`, `corCapaProgramaChangeColor` e mais 88 |
| `gravaParamLote` | D | Grava vários parâmetros numa só abertura do arquivo, por temporário e troca; na liturgia escreve o JSON e pede a sincronização da Avulsa. | `fmLiturgia.btAddClick`, `salvaItensLiturgia`, `gravaParam`, `btCopiaLitSelClick` |
| `gravaParamServer` | D | Grava o estado lido pelas páginas da transmissão em `server/file/file.ja`, por temporário e `rename`, para o navegador nunca ler pela metade. | `btLimparBBuscaClick`, `btLimparClick`, `busBibliaVersiculoKeyPress`, `DBCtrlGridBibliaBuscaClick` e mais 3 |
| `ImpExpClick` | D | Importa ou exporta o arquivo de dados indicado pela `Tag`; liturgia tem rotinas próprias. | `bsSkinButton17.OnClick`, `bsSkinButton18.OnClick` e mais 12 |
| `inputOpenDialog` | D | Abre o seletor de arquivo do campo e devolve o foco a ele. | `txtAbrirColet2.OnButtonClick`, `txtAbrirColet.OnButtonClick` |
| `inputOpenPictureDialog` | D | Abre o seletor de imagem do campo e devolve o foco a ele. | `txtCapaColet2.OnButtonClick`, `txtCapaColet.OnButtonClick` e mais 9 |
| `LerBytesArquivo` | P | Arquivo inteiro em bytes (substitui a leitura de entrada de zip do Delphi). | `leGeralSlides` |
| `lerParam` | D | Lê um parâmetro de configuração; a liturgia é lida do cache, só na thread da interface. | `dmComponentes.tmrVersaoTimer`, `fmEditorSlides.tmrTempoTimer`, `fmIniciando.Arranca`, `fmLiturgia.FormActivate` e mais 54 |
| `LjaEmUtf8` | P | Cópia UTF-8 do `slides.lja` gravado em cp1252, para o `TIniFile`. | `copiaArquivoParaSlides` |
| `miOpcExportar1Click` | D | Repassa para `botao_trmenu.OnClick(Sender)`. | `miOpcExportar1.OnClick`, `miOpcExportar2.OnClick` e mais 1 |
| `openDialog` | D | Seletor de abertura por tipo (arquivo, imagem, música, pasta…), com filtros, última pasta e seleção múltipla; devolve os caminhos separados por barra vertical. | `fmEditorSlides.brImportarClick`, `fmEditorSlides.bsSkinSpeedButton6Click`, `fmEditorSlides.btAudioClick`, `fmEditorSlides.btAbrirClick` e mais 16 |
| `processaArquivo` | D | Abre um arquivo do LouvorJA recebido pela linha de comando, pela outra instância ou por clique. | `fmIniciando.Arranca`, `abrirArquivo`, `fmTransmitir.AbreNaUi`, `fmTransmitir.Executar` |
| `ReabrePrograma` | P | Relança o programa (banco novo baixado) e encerra esta cópia. | `RestartApplication`, `verVersao`, `ImpExpClick` |
| `RecursiveDelete` | D | Apaga o conteúdo de uma pasta; no Linux delega ao `ApagaConteudoPasta`, que não segue links. | `fmEditorSlides.LimpaExtracao`, `FormDestroy` |
| `ReiniciaEstadoBotao` | P | Devolve o `TSpeedButton` ao estado normal quando o overlay do menu "roubou" o `MouseUp`. | `btAppMenuClick`, `btAppMenuVoltarClick` |
| `removeTagsHTML` | D | Remove marcas HTML por expressão regular. | `busBibliaVersiculoKeyPress`, `DBCtrlGridBibliaVersiculoClick`, `fmTransmitir.Executar` |
| `SaiCampoArquivo` | P | Chama o `OnExit` do campo depois do seletor. | `inputOpenDialog`, `inputOpenPictureDialog` |
| `saveDialog` | D | Seletor de gravação por tipo, com filtros, última pasta e nome sugerido. | `fmEditorSlides.btSalvarComoClick`, `bsSkinSpeedButton43Click`, `ExportarMusica`, `exportaLiturgiaLlja` |
| `SegundosToTime` | D | Formata segundos para exibição. | `fmEditorSlides.tmrTempoTimer`, `copiaSlidesParaArquivo`, `fmMusica.slide`, `fmMusica.tmrTempoTimer` |
| `SubstituiArquivo` | P | `MoveFileEx(REPLACE_EXISTING)`: `rename` atômico. | `gravaLiturgiaJson`, `gravaParamLote`, `sincronizaAvulsaNoPacote` |
| `TFileNameEdit.RunDialog` | P | Não abre o diálogo padrão quando há `OnButtonClick` (usa o seletor do programa). | LCL/FPC (redefinição de método herdado) |
| `verificaURL` | D | Converte o caminho entre a forma relativa gravada e a completa exibida; a lógica está em `verificaURLBase`, com uma sobrecarga por tipo de campo. | `fmItensAgendados.NormalizaArquivo`, `fmItensAgendados.txtArquivoEnter`, `fmLiturgia.edtDiretorioEnter`, `fmLiturgia.edtDiretorioExit` e mais 16 |
| `verificaURLBase` | P | `GetTableNames` do FireDAC pelo SQLdb. | `verificaURL` |
| `VersaoExe` | D | Versão do programa. No Windows vem do recurso do executável; no Linux é uma constante (`27.2.0.0`) que acompanha o `.dproj` do oficial. | `dmComponentes.tmrVersaoTimer`, `fmIniciando.Arranca`, `verVersao`, `carregaParams` e mais 1 |
| `verVersao` | D | Compara as versões do programa e do banco com as da web e, conforme a resposta, baixa o banco e reabre o programa. | `dmComponentes.tmrVersaoTimer`, `bsAppMenu1Items7Click`, `btwsDownloadClick` |

## Substitutos da WinAPI

Só existem fora do Windows, com o nome da função original, para o corpo herdado do Delphi não mudar.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AddFontResource` | P | Sem efeito: as fontes vêm do `fmFontes`. | `usaFontes` |
| `CopyFile` | P | Cópia por `TFileStream` (também usada pelo `fmAtualiza`). | `arquivoFixo`, `carregaPacoteAvulsa`, `sincronizaAvulsaNoPacote`, `importaArquivoLiturgia` e mais 2 |
| `DragAcceptFiles` | P | Sem efeito: no port os arquivos soltos chegam por `AllowDropFiles`/`OnDropFiles` (`FormDropFiles`). | `FormCreate`, `FormDestroy` |
| `GetCommandLine` | P | Linha de comando montada com `ParamStr`. | `carregaParams`, `sTabSheet16Show` |
| `GetCursorPos` | P | Repassa ao `LCLIntf` e converte o resultado para `Boolean`. | `MouseWheel` |
| `GetWindowLong` | P | Sem efeito fora do Windows; existe para o código herdado compilar. | `FormCreate` |
| `GetWindowRect` | P | Repassa ao `LCLIntf` e converte o resultado para `Boolean`. | `MouseWheel` |
| `HlinkNavigateString` | P | Abre a URL com `OpenURL`. | `AbrirnoNavegador1Click` |
| `InternetGetConnectedState` | P | Teste real por `uRede.TemConexaoInternet`. | `abreVideoOn`, `atualiza_coletaneas_web`, `verVersao`, `Button2Click` e mais 2 |
| `RemoveFontResource` | P | Sem efeito: as fontes vêm do `fmFontes`. | `usaFontes` |
| `SetWindowLong` | P | Sem efeito fora do Windows; o estilo da janela é tratado pelo LCL/Qt. | `FormCreate` |
| `ShellExecute` | P | Abre o arquivo ou URL com `OpenURL`; devolve 33 (sucesso da WinAPI). | `abrirArquivo`, `avisaCodecAusente`, `btInstalarCodecsClick`, `bsAppMenu1Items6Click` e mais 6 |

## Modo desenvolvedor

Telas e botões de manutenção do banco, visíveis só no modo desenvolvedor.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `bsSkinButton15Click` | D | Repassa para `abrirArquivo(dir_config + 'BD.mdb')` (botão "Abrir Banco de Dados"). | `bsSkinButton15.OnClick` |
| `bsSkinButton21Click` | D | Modo desenvolvedor: compara os arquivos locais com `ARQUIVOS_SISTEMA` (botão "Todos Arquivos"). | `bsSkinButton21.OnClick`, `bsSkinButton22.OnClick` e mais 2 |
| `bsSkinButton34Click` | D | Abre o `liturgia.ja` no programa padrão; se não existe, avisa (botão "Abrir Arquivo"). | `bsSkinButton34.OnClick` |
| `bsSkinButton43Click` | D | Modo desenvolvedor: refaz no banco a tabela de arquivos da Ajuda (botão "Sincronizar Arquivos"). | `bsSkinButton43.OnClick` |
| `bsSkinButton44Click` | D | Modo desenvolvedor: converte os tempos dos slides para segundos (botão "Ajustar Tempos para Segundo"). | `bsSkinButton44.OnClick` |
| `bsSkinButton45Click` | D | Modo desenvolvedor: refaz a lista de álbuns ignorados (botão "Atualizar Albuns Ignorar"). | `bsSkinButton45.OnClick` |
| `bsSkinTabSheet5Show` | D | Repassa para `AjustaLarguraCamposDBGrid(bsSkinDBGrid1)`. | `bsSkinTabSheet5.OnShow` |
| `bsSkinTabSheet6Show` | D | Modo desenvolvedor: tabela de vídeos personalizados. | `bsSkinTabSheet6.OnShow` |
| `bsSkinTabSheet7Show` | D | Modo desenvolvedor: tabela de favoritos. | `bsSkinTabSheet7.OnShow` |
| `btExecSQLClick` | D | Modo desenvolvedor: executa o SQL digitado e mostra o resultado. | `mmBDKeyUp`; `btExecSQL.OnClick` |
| `Button1Click` | D | Modo desenvolvedor: importa apresentações `.slja`/`.lja` para o banco (botão "Abrir"). | `Button1.OnClick` |
| `Button2Click` | D | Modo desenvolvedor: testa o download de um arquivo (botão "Baixa FTP"). | `Button2.OnClick` |
| `desenvolvedor` | D | Liga ou desliga o modo desenvolvedor, com senha, mostrando as ferramentas internas. | `fmEditorSlides.FormActivate`, `fmIniciando.Arranca`, `FormKeyUp`, `fmMusica.FormActivate` |
| `mmBDKeyUp` | D | F5 ou F9 executa o SQL do modo desenvolvedor. | `mmBD.OnKeyUp` |
| `sButton10Click` | D | Abre o arquivo de configuração (`ArquivoConfigJA`) no programa padrão; se não existe, avisa (botão "Abrir Arquivo"). | `sButton10.OnClick` |
| `ArquivoConfigJA` | P | Caminho do arquivo de configuração: `config<LANG>.ja` (o `fIniciando` renomeia o `config.ja`); o `config.ja` só se ainda existir. | `sButton10Click`, `sTabSheet13Show` |
| `MostraArquivoDesenvolvedor` | P | Carrega um arquivo num quadro do modo desenvolvedor; ausente ou ilegível vira aviso em PT-BR, sem janela de erro. | `sTabSheet13Show`, `sTabSheet14Show` |
| `AbreArquivoDesenvolvedor` | P | Abre o arquivo no programa padrão ou avisa que não existe. | `sButton10Click`, `bsSkinButton34Click` |
| `sTabSheet12Show` | D | Modo desenvolvedor: tabela de coletâneas personalizadas. | `sTabSheet12.OnShow` |
| `sTabSheet13Show` | D | Mostra o arquivo de configuração (`ArquivoConfigJA`) no quadro; ausente ou ilegível vira aviso no próprio quadro. | `bsSkinButton45Click`; `sTabSheet13.OnShow`, `bsSkinButton14.OnClick` |
| `sTabSheet14Show` | D | Mostra o `liturgia.ja` no quadro; ausente ou ilegível vira aviso no próprio quadro. | `sTabSheet14.OnShow`, `bsSkinButton35.OnClick` |
| `sTabSheet15Show` | D | Modo desenvolvedor: dados dos monitores. | `sTabSheet15.OnShow` |
| `sTabSheet16Show` | D | Modo desenvolvedor: linha de comando. | `sTabSheet16.OnShow` |
| `sTabSheet18Show` | D | Repassa para `DM.ADO.GetTableNames(slbTabelas.Items)`. | `sTabSheet18.OnShow` |
