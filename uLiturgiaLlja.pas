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
//
//Progresso (b14284f): como no Delphi, um stream intermediario conta os bytes
//(TFluxoProgresso). Os eventos de progresso da zipper nao servem: o pacote e
//gravado SEM compressao, e para entrada sem compressao o TUnZipper so faz um
//CopyFrom, sem OnProgressEx nenhum.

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
  //Aviso de andamento das operacoes que mexem em muitos bytes. feito e total
  //contam BYTES; nome e o arquivo da vez, para a tela ter o que mostrar.
  //
  //E retorno de chamada, e nao uma tela aqui dentro, porque esta unit nao tem
  //LCL. Quem passa decide se mostra algo e a partir de que tamanho -- ver
  //uProgressoLongo.
  TProgressoLlja = procedure(const feito, total: Int64; const nome: string) of object;

const
  //Quantas vezes a gravacao le cada arquivo de origem. Conferido no fonte da
  //zipper do FPC (TZipper.ZipOneFile), igual ao TZipFile do Delphi: a primeira
  //passada comprime para um temporario, e como sem compressao o resultado
  //nunca fica menor que o original, a segunda copia o original para o pacote.
  //Sem contar as duas, a barra chegaria ao fim na metade do tempo.
  PASSADAS_GRAVACAO = 2;

//Nome livre dentro de arquivos\. Na colisao entra um numero sequencial antes
//da extensao: "video.mp4", "video (2).mp4". O nome escolhido e ACRESCENTADO a
//usados, para a chamada seguinte ja considerar ele.
function nomeLivreNoPacote(usados: TStrings; const nomeArquivo: string): string;

//Grava o pacote. nomes e origens sao listas PARALELAS: nomes[i] e o nome
//dentro de arquivos\ e origens[i] o caminho absoluto de onde copiar.
procedure gravaLlja(const destino, jsonDoDia: string; nomes, origens: TStrings;
  progresso: TProgressoLlja = nil);

//Abre o pacote: extrai o conteudo para pastaDestino (criada se preciso) e
//devolve o texto do manifesto, que NAO vai para o disco. Levanta excecao com
//mensagem pronta quando o pacote deve ser recusado.
function abreLlja(const origem, pastaDestino: string;
  progresso: TProgressoLlja = nil): string;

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

//Selo de um arquivo: tamanho, inode e data em nanossegundos ('-' quando nao
//existe). Muda a cada gravacao. Serve ao cache de leitura da liturgia do
//fmMenu; mora aqui para o BaseUnix nao entrar no fmMenu, onde ele encobre
//nomes que o form usa.
function seloDoArquivo(const caminho: string): string;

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
  zipper, zstream{$IFDEF UNIX}, BaseUnix{$ENDIF};

type
  //Recebe o manifesto do TUnZipper em memoria.
  TLeitorManifesto = class
    Texto: string;
    procedure CriaStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
    procedure FimStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
  end;

  //Stream que repassa tudo a outro e conta os bytes lidos e escritos,
  //avisando o progresso. Na gravacao embrulha a ORIGEM (o TZipper le dela);
  //na extracao embrulha o DESTINO (o TUnZipper escreve nele).
  TFluxoProgresso = class(TStream)
  private
    FInterno: TStream;
    FDono: Boolean;
    FProgresso: TProgressoLlja;
    FFeito: PInt64;
    FTotal: Int64;
    FNome: string;
    procedure avisa(bytes: Longint);
  protected
    function GetSize: Int64; override;
  public
    constructor Create(interno: TStream; dono: Boolean;
      progresso: TProgressoLlja; feito: PInt64; const total: Int64;
      const nome: string);
    destructor Destroy; override;
    function Read(var Buffer; Count: Longint): Longint; override;
    function Write(const Buffer; Count: Longint): Longint; override;
    function Seek(const Offset: Int64; Origin: TSeekOrigin): Int64; override;
  end;

  //Extracao com progresso: no lugar do arquivo que o TUnZipper criaria, da a
  //ele um TFluxoProgresso sobre esse mesmo arquivo.
  TExtratorProgresso = class
    FBase: string;
    FUtf8: Boolean;
    FProgresso: TProgressoLlja;
    FFeito: Int64;
    FTotal: Int64;
    procedure CriaStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
    procedure FimStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
  end;

constructor TFluxoProgresso.Create(interno: TStream; dono: Boolean;
  progresso: TProgressoLlja; feito: PInt64; const total: Int64;
  const nome: string);
begin
  inherited Create;
  FInterno := interno;
  FDono := dono;
  FProgresso := progresso;
  FFeito := feito;
  FTotal := total;
  FNome := nome;
end;

destructor TFluxoProgresso.Destroy;
begin
  if FDono then
    FInterno.Free;
  inherited Destroy;
end;

procedure TFluxoProgresso.avisa(bytes: Longint);
begin
  if (bytes <= 0) then
    Exit;

  FFeito^ := FFeito^ + bytes;

  if Assigned(FProgresso) then
    FProgresso(FFeito^, FTotal, FNome);
end;

function TFluxoProgresso.GetSize: Int64;
begin
  Result := FInterno.Size;
end;

function TFluxoProgresso.Read(var Buffer; Count: Longint): Longint;
begin
  Result := FInterno.Read(Buffer, Count);
  avisa(Result);
end;

function TFluxoProgresso.Write(const Buffer; Count: Longint): Longint;
begin
  Result := FInterno.Write(Buffer, Count);
  avisa(Result);
end;

function TFluxoProgresso.Seek(const Offset: Int64; Origin: TSeekOrigin): Int64;
begin
  Result := FInterno.Seek(Offset, Origin);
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

procedure TExtratorProgresso.CriaStream(Sender: TObject; var AStream: TStream;
  AItem: TFullZipFileEntry);
var
  nome, alvo: string;
begin
  //O mesmo nome que o TUnZipper usaria (UseUTF8), com a mesma conferencia
  //de caminho que o abreLlja ja fez antes de pedir a extracao.
  if FUtf8
    then nome := AItem.UTF8ArchiveFileName
    else nome := AItem.ArchiveFileName;

  if not nomeSeguroNoPacote(nome) then
    raise Exception.Create('Liturgia: entrada com caminho inválido no pacote: ' + nome);

  alvo := FBase + caminhoLocal(nome);
  ForceDirectories(ExtractFilePath(alvo));
  AStream := TFluxoProgresso.Create(TFileStream.Create(alvo, fmCreate), True,
                                    FProgresso, @FFeito, FTotal,
                                    ExtractFileName(alvo));
end;

procedure TExtratorProgresso.FimStream(Sender: TObject; var AStream: TStream;
  AItem: TFullZipFileEntry);
begin
  FreeAndNil(AStream);
end;

//Liga o extrator ao TUnZipper para as entradas de lista, com o total em
//bytes delas (tamanho do diretorio central).
function preparaExtrator(unz: TUnZipper; lista: TStrings; const base: string;
  progresso: TProgressoLlja): TExtratorProgresso;
var
  i: Integer;
begin
  Result := TExtratorProgresso.Create;
  Result.FBase := IncludeTrailingPathDelimiter(base);
  Result.FUtf8 := unz.UseUTF8;
  Result.FProgresso := progresso;
  Result.FFeito := 0;
  Result.FTotal := 0;

  for i := 0 to unz.Entries.Count - 1 do
    if (lista.IndexOf(unz.Entries[i].ArchiveFileName) >= 0) then
      Result.FTotal := Result.FTotal + unz.Entries[i].Size;

  unz.OnCreateStream := @Result.CriaStream;
  unz.OnDoneStream := @Result.FimStream;
end;

function tamanhoDoArquivo(const caminho: string): Int64;
var
  f: TSearchRec;
begin
  Result := 0;

  if (FindFirst(caminho, faAnyFile, f) = 0) then
  try
    Result := f.Size;
  finally
    FindClose(f);
  end;
end;

procedure gravaLlja(const destino, jsonDoDia: string; nomes, origens: TStrings;
  progresso: TProgressoLlja);
var
  zip: TZipper;
  manifesto: TStringStream;
  ent: TZipFileEntry;
  fluxos: TList;
  i: Integer;
  nome, origem: string;
  total, feito: Int64;
begin
  if (nomes = nil) <> (origens = nil) then
    raise Exception.Create('Liturgia: listas de arquivos do pacote inconsistentes.');

  if (nomes <> nil) and (nomes.Count <> origens.Count) then
    raise Exception.Create('Liturgia: listas de arquivos do pacote com tamanhos diferentes.');

  total := 0;
  feito := 0;

  if Assigned(progresso) and (origens <> nil) then
    for i := 0 to origens.Count - 1 do
      total := total + tamanhoDoArquivo(Trim(origens[i])) * PASSADAS_GRAVACAO;

  //Os fluxos de origem ficam abertos ate o ZipAllFiles: o TZipper so le as
  //entradas no fim, e nao libera stream que nao criou.
  fluxos := TList.Create;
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
        if not Assigned(progresso) then
          ent := zip.Entries.AddFileEntry(origem, PASTA_ARQUIVOS_LLJA + '/' + nome)
        else
        begin
          //Com progresso a origem vai por fluxo, para o aviso sair durante a
          //copia de cada arquivo, e nao so entre um e outro.
          fluxos.Add(TFluxoProgresso.Create(
            TFileStream.Create(origem, fmOpenRead or fmShareDenyWrite), True,
            progresso, @feito, total, nome));
          ent := zip.Entries.AddFileEntry(TStream(fluxos[fluxos.Count - 1]),
                                          PASTA_ARQUIVOS_LLJA + '/' + nome);
        end;
        ent.CompressionLevel := clnone;
      end;

    zip.ZipAllFiles;
  finally
    zip.Free;
    manifesto.Free;
    for i := 0 to fluxos.Count - 1 do
      TObject(fluxos[i]).Free;
    fluxos.Free;
  end;
end;

function abreLlja(const origem, pastaDestino: string;
  progresso: TProgressoLlja): string;
var
  unz: TUnZipper;
  leitor: TLeitorManifesto;
  extrator: TExtratorProgresso;
  arquivos: TStringList;
  i: Integer;
  nome, base, nomeManifesto: string;
begin
  Result := '';
  base := IncludeTrailingPathDelimiter(pastaDestino);
  nomeManifesto := '';

  if not FileExists(origem) then
    raise Exception.Create('Liturgia: arquivo não encontrado: ' + origem);

  extrator := nil;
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

      if Assigned(progresso) then
        extrator := preparaExtrator(unz, arquivos, base, progresso);

      unz.UnZipFiles(arquivos);
    end;

    { manifesto: segunda passada, direto para a memoria }
    unz.OnCreateStream := @leitor.CriaStream;
    unz.OnDoneStream := @leitor.FimStream;
    unz.UnZipFile(nomeManifesto);
    Result := leitor.Texto;
  finally
    unz.Free;
    extrator.Free;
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
  extrator: TExtratorProgresso;
  pedidos: TStringList;
  i, j: Integer;
  nome, curto, base: string;
  pedido: Boolean;
begin
  Result := 0;

  if (nomes = nil) or (nomes.Count = 0) or not FileExists(origem) then
    Exit;

  base := IncludeTrailingPathDelimiter(pastaDestino);
  extrator := nil;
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

    unz.OutputPath := base;

    if Assigned(progresso) then
      extrator := preparaExtrator(unz, pedidos, base, progresso);

    unz.UnZipFiles(pedidos);
    Result := pedidos.Count;
  finally
    unz.Free;
    extrator.Free;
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

function seloDoArquivo(const caminho: string): string;
{$IFDEF UNIX}
var
  st: BaseUnix.Stat;
begin
  if (fpStat(caminho, st) <> 0) then
    Exit('-');
  Result := IntToStr(st.st_size) + ':' + IntToStr(st.st_ino) + ':' +
            IntToStr(st.st_mtime) + '.' + IntToStr(st.st_mtime_nsec);
end;
{$ELSE}
var
  sr: TSearchRec;
begin
  if (FindFirst(caminho, faAnyFile, sr) <> 0) then
    Exit('-');
  try
    Result := IntToStr(sr.Size) + ':' + IntToStr(sr.Time);
  finally
    FindClose(sr);
  end;
end;
{$ENDIF}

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
