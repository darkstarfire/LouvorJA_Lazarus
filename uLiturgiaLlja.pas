unit uLiturgiaLlja;

//Liturgia de UM dia em arquivo: o .llja.
//
//E um zip com o JSON de troca de uma liturgia (liturgia.json, o MESMO formato
//do arquivo interno -- ver uLiturgia) mais a subpasta arquivos\ com o que os
//itens de tipo arquivo apontam. Serve para montar a liturgia em casa e levar
//para a igreja, onde esses arquivos nao existem.
//
//Dentro do pacote o dir dos itens de arquivo e relativo a pasta do pacote e
//dir_info vale 'L'. O 'L' NAO sai daqui: na leitura ele e resolvido para
//caminho absoluto e o item volta a ser um arquivo comum, com dir_info 'E'.
//Por isso nem a reproducao nem a edicao da liturgia sabem que o .llja existe.
//
//Zip de terceiro e entrada nao confiavel, e a validacao e dupla, como pediu o
//desenho: nomeSeguroNoPacote recusa entrada que tente escapar da pasta (..\,
//caminho absoluto, unidade) na extracao, e resolveDirDoPacote confere outra
//vez o caminho JA resolvido na leitura do manifesto.
//
//PORTE LAZARUS/FPC (do uLiturgiaLlja.pas do Delphi, PR #47):
//- System.Zip -> zipper (TZipper / TUnZipper), so em gravaLlja e abreLlja.
//  Nomes das entradas em UTF-8 (UseLanguageEncoding/UseUTF8), para arquivos
//  com acento viajarem entre Windows e Linux;
//- abreLlja confere TODOS os nomes antes de extrair qualquer coisa (o
//  Delphi lia entrada a entrada; aqui a extracao e em lote);
//- o manifesto continua so em memoria (OnCreateStream/OnDoneStream).
//
//Correcoes do oficial de 2026-12 no pacote da Avulsa (bd117fb, 4a4a7f1):
//repoeDoPacote e pastaDifereDoPacote, tambem sobre o TUnZipper. O 3a7ea06
//(extracao em fluxo) nao se aplica: o TUnZipper ja grava direto no arquivo,
//sem carregar a entrada inteira na memoria.

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  //Manifesto dentro do pacote: JSON no formato de troca, com UMA liturgia.
  //O nome do desenho original (liturgia.lja) e aceito na leitura.
  MANIFESTO_LLJA = 'liturgia.json';
  MANIFESTO_LLJA_ALT = 'liturgia.lja';

  //Subpasta do pacote onde os arquivos dos itens viajam.
  PASTA_ARQUIVOS_LLJA = 'arquivos';

  //Valor de dir_info que diz "relativo a pasta da liturgia". So existe dentro
  //do pacote, nunca no liturgia.json nem no liturgia.ja.
  DIR_INFO_LOCAL = 'L';

type
  //Aviso de andamento de uma operacao no pacote: bytes feitos, total e o
  //arquivo da vez. Mesma assinatura do oficial (b14284f), para a janela de
  //progresso (uProgressoLongo) poder ser ligada direto quando entrar.
  TProgressoLlja = procedure(const feito, total: Int64; const nome: string) of object;

//Nome livre dentro de arquivos\. Na colisao entra um numero sequencial antes
//da extensao: "video.mp4", "video (2).mp4". O nome escolhido e ACRESCENTADO a
//usados, para a chamada seguinte ja considerar ele.
function nomeLivreNoPacote(usados: TStrings; const nomeArquivo: string): string;

//Grava o pacote. nomes e origens sao listas PARALELAS: nomes[i] e o nome
//dentro de arquivos\ e origens[i] o caminho absoluto de onde copiar.
procedure gravaLlja(const destino, jsonDoDia: string; nomes, origens: TStrings);

//Abre o pacote: extrai o conteudo para pastaDestino (criada se preciso) e
//devolve o texto do manifesto, que NAO vai para o disco. Levanta excecao com
//mensagem pronta quando o pacote deve ser recusado.
function abreLlja(const origem, pastaDestino: string): string;

//Repoe na pasta de extracao os arquivos que o pacote tem e a pasta nao.
//Devolve quantos repos.
//
//EXISTE POR CAUSA DE UMA PERDA REAL (oficial, bd117fb): a remontagem do
//.llja monta a lista de arquivos a partir da PASTA DE EXTRACAO, entao pasta
//sem o arquivo produzia pacote sem o arquivo. Repor antes de remontar fecha
//isso.
//
//Repoe SO os nomes pedidos, nunca o pacote todo: quem chama passa os nomes
//que os itens ainda citam. Repor tudo desfaria a faxina do carregamento, que
//e o jeito sancionado de um arquivo sair do pacote.
//
//Nunca passa por cima do que ja esta na pasta: o que esta la e o que o
//usuario tem agora, e pode ser mais novo que o do pacote. Nome que o pacote
//tambem nao tem e ignorado -- ai o arquivo nao existe em lugar nenhum.
//
//pastaDestino e a RAIZ da extracao (a mesma do abreLlja): a entrada
//arquivos/nome vai para pastaDestino/arquivos/nome.
function repoeDoPacote(const origem, pastaDestino: string; nomes: TStrings;
  progresso: TProgressoLlja = nil): Integer;

//Algum arquivo da pasta de extracao difere do que esta no pacote?
//
//Serve para o arquivo EDITADO (oficial, 4a4a7f1): quem abre o .pptx da
//Avulsa, edita e salva nao mexe na liturgia, entao nada pedia a regravacao
//do pacote -- e o dir_temp e apagado ao fechar o programa, levando a edicao.
//
//Compara TAMANHO, e so: a extracao grava o arquivo com a data de agora, entao
//a data sempre diferiria. Edicao que deixe o arquivo do mesmo tamanho exato
//passa batido, e e o preco de uma pergunta que roda ao fechar e tem de ser
//barata (le so o diretorio central do zip).
function pastaDifereDoPacote(const origem, pastaDestino: string): Boolean;

//Resolve o dir de um item do pacote para caminho absoluto dentro de
//pastaLiturgia. Devolve vazio quando o caminho escapa dela.
function resolveDirDoPacote(const pastaLiturgia, dir: string): string;

//True quando a entrada do zip pode ser extraida com seguranca.
function nomeSeguroNoPacote(const nome: string): Boolean;

//Entrada que representa diretorio, nao arquivo: e pulada, nao recusada.
function ehPastaNoPacote(const nome: string): Boolean;

//Nome do arquivo quando ele esta DIRETAMENTE dentro de pasta; vazio quando
//esta em outro lugar. Serve para a sincronizacao saber o que ja faz parte
//do pacote e o que veio de fora e precisa ser copiado para dentro.
function nomeDentroDaPasta(const caminho, pasta: string): string;

implementation

uses
  zipper, zstream;

type
  //Recebe o manifesto do TUnZipper em memoria.
  TLeitorManifesto = class
    Texto: string;
    procedure CriaStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
    procedure FimStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
  end;

  //Liga os eventos do TUnZipper ao TProgressoLlja: o OnStartFile da o nome
  //da vez, o OnProgressEx os bytes do lote inteiro.
  TPonteProgresso = class
    FProgresso: TProgressoLlja;
    FNome: string;
    procedure Comeca(Sender: TObject; const AFileName: string);
    procedure Anda(Sender: TObject; const ATotPos, ATotSize: Int64);
  end;

procedure TPonteProgresso.Comeca(Sender: TObject; const AFileName: string);
begin
  FNome := ExtractFileName(AFileName);
end;

procedure TPonteProgresso.Anda(Sender: TObject; const ATotPos, ATotSize: Int64);
begin
  FProgresso(ATotPos, ATotSize, FNome);
end;


//Separador do zip e a barra normal, mas pacote feito no Windows pode trazer a
//invertida. Tudo e comparado na forma normalizada.
function comBarraNormal(const nome: string): string;
begin
  Result := StringReplace(Trim(nome), '\', '/', [rfReplaceAll]);
end;

function caminhoLocal(const nome: string): string;
begin
  Result := StringReplace(comBarraNormal(nome), '/', PathDelim, [rfReplaceAll]);
end;

function ehPastaNoPacote(const nome: string): Boolean;
var
  s: string;
begin
  s := comBarraNormal(nome);
  Result := (s = '') or (Copy(s, Length(s), 1) = '/');
end;

function nomeSeguroNoPacote(const nome: string): Boolean;
var
  s: string;
begin
  Result := False;
  s := comBarraNormal(nome);

  if (s = '') then
    Exit;

  //Unidade (c:\...) ou caminho de rede.
  if (Pos(':', s) > 0) then
    Exit;

  //Raiz.
  if (Copy(s, 1, 1) = '/') then
    Exit;

  //Sobe de pasta, em qualquer posicao.
  if (s = '..') or (Copy(s, 1, 3) = '../') or (Pos('/../', s) > 0) or
     (Copy(s, Length(s) - 2, 3) = '/..') then
    Exit;

  Result := True;
end;

//Nome de arquivo igual, com o criterio do sistema: no Linux 'A.mp4' e 'a.mp4'
//sao dois arquivos, como no jaUsados do fmMenu.
function mesmoNomeArquivo(const a, b: string): Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := SameText(a, b);
  {$ELSE}
  Result := (a = b);
  {$ENDIF}
end;

//A entrada e um arquivo de arquivos/ (e nao o manifesto nem outra coisa)?
function ehArquivoDoPacote(const nome: string): Boolean;
var
  s: string;
begin
  s := comBarraNormal(nome);
  Result := not ehPastaNoPacote(nome) and nomeSeguroNoPacote(nome) and
            SameText(Copy(s, 1, Length(PASTA_ARQUIVOS_LLJA) + 1),
                     PASTA_ARQUIVOS_LLJA + '/');
end;

function nomeLivreNoPacote(usados: TStrings; const nomeArquivo: string): string;
var
  base, ext, tentativa: string;
  n: Integer;
begin
  base := ExtractFileName(Trim(nomeArquivo));

  if (base = '') then
    base := 'arquivo';

  ext := ExtractFileExt(base);
  base := Copy(base, 1, Length(base) - Length(ext));

  tentativa := base + ext;
  n := 1;

  while (usados <> nil) and (usados.IndexOf(tentativa) >= 0) do
  begin
    Inc(n);
    tentativa := base + ' (' + IntToStr(n) + ')' + ext;
  end;

  if (usados <> nil) then
    usados.Add(tentativa);

  Result := tentativa;
end;

function nomeDentroDaPasta(const caminho, pasta: string): string;
var
  base: string;
begin
  Result := '';

  if (Trim(caminho) = '') or (Trim(pasta) = '') then
    Exit;

  base := IncludeTrailingPathDelimiter(ExpandFileName(pasta));

  if not SameText(ExtractFilePath(ExpandFileName(caminho)), base) then
    Exit;

  Result := ExtractFileName(caminho);
end;

//Texto UTF-8, pulando o BOM se o manifesto vier com um.
function textoUtf8(const dados: string): string;
begin
  if Copy(dados, 1, 3) = #$EF#$BB#$BF then
    Result := Copy(dados, 4, MaxInt)
  else
    Result := dados;
end;

procedure TLeitorManifesto.CriaStream(Sender: TObject; var AStream: TStream;
  AItem: TFullZipFileEntry);
begin
  AStream := TStringStream.Create('');
end;

procedure TLeitorManifesto.FimStream(Sender: TObject; var AStream: TStream;
  AItem: TFullZipFileEntry);
begin
  Texto := textoUtf8(TStringStream(AStream).DataString);
  FreeAndNil(AStream);
end;

procedure gravaLlja(const destino, jsonDoDia: string; nomes, origens: TStrings);
var
  zip: TZipper;
  manifesto: TStringStream;
  ent: TZipFileEntry;
  i: Integer;
  nome, origem: string;
begin
  if (nomes = nil) <> (origens = nil) then
    raise Exception.Create('Liturgia: listas de arquivos do pacote inconsistentes.');

  if (nomes <> nil) and (nomes.Count <> origens.Count) then
    raise Exception.Create('Liturgia: listas de arquivos do pacote com tamanhos diferentes.');

  manifesto := TStringStream.Create(jsonDoDia);
  zip := TZipper.Create;
  try
    zip.FileName := destino;
    zip.UseLanguageEncoding := True;  { nomes em UTF-8 }

    zip.Entries.AddFileEntry(manifesto, MANIFESTO_LLJA);

    if (nomes <> nil) then
      for i := 0 to nomes.Count - 1 do
      begin
        nome := Trim(nomes[i]);
        origem := Trim(origens[i]);

        if (nome = '') or (origem = '') or not FileExists(origem) then
          Continue;

        //Sem compressao: mp3, opus e jpg ja sao comprimidos, e o pacote e
        //regravado a cada mexida na guia Avulsa. Recomprimir custaria
        //tempo sem tirar um byte.
        ent := zip.Entries.AddFileEntry(origem, PASTA_ARQUIVOS_LLJA + '/' + nome);
        ent.CompressionLevel := clnone;
      end;

    zip.ZipAllFiles;
  finally
    zip.Free;
    manifesto.Free;
  end;
end;

function abreLlja(const origem, pastaDestino: string): string;
var
  unz: TUnZipper;
  leitor: TLeitorManifesto;
  arquivos: TStringList;
  i: Integer;
  nome, base, nomeManifesto: string;
begin
  Result := '';
  base := IncludeTrailingPathDelimiter(pastaDestino);
  nomeManifesto := '';

  if not FileExists(origem) then
    raise Exception.Create('Liturgia: arquivo não encontrado: ' + origem);

  arquivos := TStringList.Create;
  leitor := TLeitorManifesto.Create;
  unz := TUnZipper.Create;
  try
    unz.FileName := origem;
    unz.UseUTF8 := True;
    try
      unz.Examine;
    except
      on E: Exception do
        raise Exception.Create('Este arquivo não parece ser uma liturgia ' +
          '(não é um pacote válido): ' + E.Message);
    end;

    //Confere TODAS as entradas antes de extrair qualquer uma.
    for i := 0 to unz.Entries.Count - 1 do
    begin
      nome := unz.Entries[i].ArchiveFileName;

      if ehPastaNoPacote(nome) then
        Continue;

      if not nomeSeguroNoPacote(nome) then
        raise Exception.Create(
          'Este arquivo de liturgia tem uma entrada com caminho inválido (' +
          nome + ') e não pode ser aberto.');

      //O manifesto fica so em memoria: no disco ele nao serve para nada e
      //poderia ser confundido com o liturgia.json do programa.
      if SameText(comBarraNormal(nome), MANIFESTO_LLJA) or
         SameText(comBarraNormal(nome), MANIFESTO_LLJA_ALT) then
      begin
        if nomeManifesto = '' then
          nomeManifesto := nome;
        Continue;
      end;

      arquivos.Add(nome);
    end;

    if (nomeManifesto = '') then
      raise Exception.Create(
        'Este arquivo não parece ser uma liturgia: falta o ' + MANIFESTO_LLJA +
        ' dentro dele.');

    if not ForceDirectories(base) then
      raise Exception.Create('Liturgia: não foi possível criar a pasta ' + base);

    if (arquivos.Count > 0) then
    begin
      unz.OutputPath := base;
      unz.UnZipFiles(arquivos);
    end;

    { manifesto: segunda passada, direto para a memoria }
    unz.OnCreateStream := @leitor.CriaStream;
    unz.OnDoneStream := @leitor.FimStream;
    unz.UnZipFile(nomeManifesto);
    Result := leitor.Texto;
  finally
    unz.Free;
    leitor.Free;
    arquivos.Free;
  end;

  if (Trim(Result) = '') then
    raise Exception.Create(
      'Este arquivo não parece ser uma liturgia: o ' + MANIFESTO_LLJA +
      ' dentro dele está vazio.');
end;

function repoeDoPacote(const origem, pastaDestino: string; nomes: TStrings;
  progresso: TProgressoLlja): Integer;
var
  unz: TUnZipper;
  ponte: TPonteProgresso;
  pedidos: TStringList;
  i, j: Integer;
  nome, curto, base: string;
  pedido: Boolean;
begin
  Result := 0;

  if (nomes = nil) or (nomes.Count = 0) or not FileExists(origem) then
    Exit;

  base := IncludeTrailingPathDelimiter(pastaDestino);
  ponte := nil;
  pedidos := TStringList.Create;
  unz := TUnZipper.Create;
  try
    unz.FileName := origem;
    unz.UseUTF8 := True;
    unz.Examine;

    for i := 0 to unz.Entries.Count - 1 do
    begin
      nome := unz.Entries[i].ArchiveFileName;

      if not ehArquivoDoPacote(nome) then
        Continue;

      curto := ExtractFileName(caminhoLocal(nome));

      //Comparacao feita AQUI, e nao por nomes.IndexOf: assim a funcao nao
      //depende do CaseSensitive que quem chama pos na lista.
      pedido := False;
      for j := 0 to nomes.Count - 1 do
        if mesmoNomeArquivo(Trim(nomes[j]), curto) then
        begin
          pedido := True;
          Break;
        end;

      if pedido and not FileExists(base + caminhoLocal(nome)) then
        pedidos.Add(nome);
    end;

    if (pedidos.Count = 0) then
      Exit;

    if Assigned(progresso) then
    begin
      ponte := TPonteProgresso.Create;
      ponte.FProgresso := progresso;
      unz.OnStartFile := @ponte.Comeca;
      unz.OnProgressEx := @ponte.Anda;
    end;

    unz.OutputPath := base;
    unz.UnZipFiles(pedidos);
    Result := pedidos.Count;
  finally
    unz.Free;
    ponte.Free;
    pedidos.Free;
  end;
end;

function pastaDifereDoPacote(const origem, pastaDestino: string): Boolean;
var
  unz: TUnZipper;
  pasta, nome: string;
  f: TSearchRec;
  j: Integer;
  achou: Boolean;
begin
  Result := False;

  pasta := IncludeTrailingPathDelimiter(
             IncludeTrailingPathDelimiter(pastaDestino) + PASTA_ARQUIVOS_LLJA);

  if not DirectoryExists(pasta) or not FileExists(origem) then
    Exit;

  unz := TUnZipper.Create;
  try
    unz.FileName := origem;
    unz.UseUTF8 := True;
    unz.Examine;

    if FindFirst(pasta + AllFilesMask, faAnyFile, f) = 0 then
    try
      repeat
        if (f.Attr and faDirectory) <> 0 then
          Continue;

        achou := False;

        for j := 0 to unz.Entries.Count - 1 do
        begin
          nome := unz.Entries[j].ArchiveFileName;

          if ehArquivoDoPacote(nome) and
             mesmoNomeArquivo(ExtractFileName(caminhoLocal(nome)), f.Name) then
          begin
            achou := True;

            if (unz.Entries[j].Size <> f.Size) then
              Exit(True);

            Break;
          end;
        end;

        //Arquivo na pasta que o pacote nao tem: ou e novidade que ainda nao
        //foi guardada, ou sobra que a faxina vai tirar. Nos dois casos
        //regravar e o certo.
        if not achou then
          Exit(True);
      until FindNext(f) <> 0;
    finally
      FindClose(f);
    end;
  finally
    unz.Free;
  end;
end;

function resolveDirDoPacote(const pastaLiturgia, dir: string): string;
var
  base, alvo: string;
begin
  Result := '';

  if (Trim(dir) = '') or (Trim(pastaLiturgia) = '') then
    Exit;

  //Primeira trava: o nome em si.
  if not nomeSeguroNoPacote(dir) then
    Exit;

  base := IncludeTrailingPathDelimiter(ExpandFileName(pastaLiturgia));
  alvo := ExpandFileName(base + caminhoLocal(dir));

  //Segunda trava: o caminho JA resolvido tem de continuar dentro da pasta.
  //ExpandFileName desfaz o que sobrou de .. e de separador repetido.
  if (Length(alvo) <= Length(base)) or
     not SameText(Copy(alvo, 1, Length(base)), base) then
    Exit;

  Result := alvo;
end;

end.
