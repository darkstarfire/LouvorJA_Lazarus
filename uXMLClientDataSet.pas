unit uXMLClientDataSet;

{$mode objfpc}{$H+}

{ Leitura e gravacao dos XML de dados do usuario (itensAgendados.xml,
  itensAgendadosCategorias.xml) no formato do TClientDataSet do Delphi.

  O TBufDataset do FPC difere do TClientDataSet em tres pontos:
  - LoadFromFile com o dataset aberto nao le nada (o Open nao reabre). O DM
    cria esses datasets abertos, entao ao reabrir o programa os itens e as
    categorias nao apareciam e a gravacao seguinte sobrescrevia o arquivo.
    O TClientDataSet recarrega mesmo aberto: CarregaXML fecha antes.
  - Data: o Delphi grava campo date como "20261208"; o FPC gravava o texto
    no formato local ("8-12-26") e nao lia o do Delphi (EConvertError, o
    arquivo inteiro deixava de carregar). Aqui grava como o Delphi e le os
    dois formatos (arquivos ja gravados pelo port continuam validos).
  - Atributos WIDTH/SUBTYPE: o Delphi grava em maiusculas e o FPC so le
    "subtype" em minusculas; o campo memo ARQUIVO de um XML do Delphi virava
    binario. Le os dois e grava como o Delphi. }

interface

uses
  Classes, SysUtils, DB, BufDataset, XMLDatapacketReader, DOM;

type
  { leitor/gravador XML compativel com o TClientDataSet (MIDAS) }
  TXMLDatapacketReaderCDS = class(TXMLDatapacketReader)
  public
    procedure LoadFieldDefs(var AnAutoIncValue: Integer); override;
    procedure StoreFieldDefs(AnAutoIncValue: Integer); override;
    procedure StoreRecord(ARowState: TRowState; AUpdOrder: Integer = 0); override;
    procedure RestoreRecord; override;
  end;

{ Le o arquivo no dataset (aberto ou fechado), como o
  TClientDataSet.LoadFromFile. Arquivo ilegivel: o dataset fica aberto e
  vazio, com os campos de antes, uma copia do arquivo e guardada em
  <arquivo>.erro (a gravacao seguinte o substituiria) e o resultado e False. }
function CarregaXML(ds: TBufDataset; const arquivo: string): Boolean;

{ Grava o dataset no arquivo em formato compativel com o Delphi. Escreve num
  temporario e troca no fim: uma falha no meio nao destroi o arquivo. }
procedure GravaXML(ds: TBufDataset; const arquivo: string);

{ "20261208" (Delphi, tambem com hora "20261208T...") ou o texto local do
  FPC ("8-12-26", gravado pelo port antes desta correcao). }
function LeDataXML(const s: string; out data: TDateTime): Boolean;

implementation

function LeDataXML(const s: string; out data: TDateTime): Boolean;
var
  i: Integer;
  digitos: Boolean;
begin
  digitos := Length(s) >= 8;
  if digitos then
    for i := 1 to 8 do
      if not (s[i] in ['0'..'9']) then
      begin
        digitos := False;
        Break;
      end;
  if digitos and ((Length(s) = 8) or (s[9] = 'T')) then
    Result := TryEncodeDate(StrToInt(Copy(s, 1, 4)), StrToInt(Copy(s, 5, 2)),
      StrToInt(Copy(s, 7, 2)), data)
  else
    Result := TryStrToDate(s, data, DefaultFormatSettings);
end;

function TipoComSubtipo(const tipo, subtipo: string; out ft: TFieldType): Boolean;
var
  t: string;
begin
  t := LowerCase(tipo + ':' + subtipo);
  Result := True;
  if t = 'bin.hex:text' then ft := ftMemo
  else if t = 'bin.hex:widetext' then ft := ftWideMemo
  else if t = 'bin.hex:binary' then ft := ftBlob
  else if t = 'bin.hex:graphics' then ft := ftGraphic
  else Result := False;
end;

{ TXMLDatapacketReaderCDS }

procedure TXMLDatapacketReaderCDS.LoadFieldDefs(var AnAutoIncValue: Integer);
var
  i: Integer;
  no: TDOMNode;
  el: TDOMElement;
  def: TFieldDef;
  ft: TFieldType;
begin
  inherited LoadFieldDefs(AnAutoIncValue);
  { SUBTYPE do Delphi (o FPC so le "subtype") }
  for i := 0 to FieldsNode.ChildNodes.Count - 1 do
  begin
    no := FieldsNode.ChildNodes[i];
    if (no.CompareName('FIELD') <> 0) or not (no is TDOMElement) then Continue;
    el := TDOMElement(no);
    if el.hasAttribute('subtype') or not el.hasAttribute('SUBTYPE') then Continue;
    def := TFieldDef(DataSet.FieldDefs.Find(string(el.GetAttribute('attrname'))));
    if (def <> nil) and
       TipoComSubtipo(string(el.GetAttribute('fieldtype')), string(el.GetAttribute('SUBTYPE')), ft) then
      def.DataType := ft;
  end;
end;

procedure TXMLDatapacketReaderCDS.StoreFieldDefs(AnAutoIncValue: Integer);
var
  i: Integer;
  no: TDOMNode;
  el: TDOMElement;

  procedure Maiuscula(const nome: string);
  begin
    if el.hasAttribute(DOMString(nome)) then
    begin
      el.SetAttribute(DOMString(UpperCase(nome)), el.GetAttribute(DOMString(nome)));
      el.RemoveAttribute(DOMString(nome));
    end;
  end;

begin
  inherited StoreFieldDefs(AnAutoIncValue);
  for i := 0 to FieldsNode.ChildNodes.Count - 1 do
  begin
    no := FieldsNode.ChildNodes[i];
    if not (no is TDOMElement) then Continue;
    el := TDOMElement(no);
    Maiuscula('width');
    Maiuscula('subtype');
  end;
end;

procedure TXMLDatapacketReaderCDS.StoreRecord(ARowState: TRowState; AUpdOrder: Integer);
var
  i: Integer;
  no: TDOMElement;
  campo: TField;
begin
  inherited StoreRecord(ARowState, AUpdOrder);
  if not (FRowDataNode.LastChild is TDOMElement) then Exit;
  no := TDOMElement(FRowDataNode.LastChild);
  for i := 0 to DataSet.FieldDefs.Count - 1 do
    if DataSet.FieldDefs[i].DataType = ftDate then
    begin
      campo := DataSet.Fields.FieldByNumber(DataSet.FieldDefs[i].FieldNo);
      if (campo <> nil) and not campo.IsNull then
        no.SetAttribute(DOMString(DataSet.FieldDefs[i].Name),
          DOMString(FormatDateTime('yyyymmdd', campo.AsDateTime)));
    end;
end;

procedure TXMLDatapacketReaderCDS.RestoreRecord;
var
  i, n: Integer;
  el: TDOMElement;
  nomes, valores: array of DOMString;
  data: TDateTime;
  campo: TField;
begin
  if not (FRecordNode is TDOMElement) then
  begin
    inherited RestoreRecord;
    Exit;
  end;
  el := TDOMElement(FRecordNode);
  { tira as datas do no para o leitor do FPC nao tentar converte-las }
  n := 0;
  SetLength(nomes, DataSet.FieldDefs.Count);
  SetLength(valores, DataSet.FieldDefs.Count);
  for i := 0 to DataSet.FieldDefs.Count - 1 do
    if (DataSet.FieldDefs[i].DataType = ftDate) and
       el.hasAttribute(DOMString(DataSet.FieldDefs[i].Name)) then
    begin
      nomes[n] := DOMString(DataSet.FieldDefs[i].Name);
      valores[n] := el.GetAttribute(nomes[n]);
      el.RemoveAttribute(nomes[n]);
      Inc(n);
    end;
  try
    inherited RestoreRecord;
    for i := 0 to n - 1 do
    begin
      campo := DataSet.FieldByName(string(nomes[i]));
      if LeDataXML(string(valores[i]), data) then
        campo.AsDateTime := data
      else
        campo.Clear;   { data ilegivel: o registro carrega, sem data }
    end;
  finally
    for i := 0 to n - 1 do
      el.SetAttribute(nomes[i], valores[i]);
  end;
end;

{ carga e gravacao }

procedure GuardaCopia(const arquivo: string);
var
  origem, destino: TFileStream;
begin
  if FileExists(arquivo + '.erro') then Exit;   { guarda a primeira versao }
  try
    origem := TFileStream.Create(arquivo, fmOpenRead or fmShareDenyNone);
    try
      destino := TFileStream.Create(arquivo + '.erro', fmCreate);
      try
        destino.CopyFrom(origem, 0);
      finally
        destino.Free;
      end;
    finally
      origem.Free;
    end;
  except
    { sem a copia segue igual: o dataset ja esta vazio e utilizavel }
  end;
end;

function CarregaXML(ds: TBufDataset; const arquivo: string): Boolean;
var
  defs: TFieldDefs;
  fs: TFileStream;
  leitor: TXMLDatapacketReaderCDS;
  indice: string;
begin
  Result := True;
  indice := ds.IndexFieldNames;   { ordem (NOME/DATA), como no Delphi }
  defs := TFieldDefs.Create(ds);
  try
    defs.Assign(ds.FieldDefs);
    ds.Close;
    try
      fs := TFileStream.Create(arquivo, fmOpenRead or fmShareDenyWrite);
      try
        leitor := TXMLDatapacketReaderCDS.Create(ds, fs);
        try
          ds.SetDatasetPacket(leitor);
        finally
          leitor.Free;
        end;
      finally
        fs.Free;
      end;
    except
      Result := False;
      ds.Close;
      ds.FieldDefs.Assign(defs);
      ds.CreateDataSet;
      GuardaCopia(arquivo);
    end;
    { reconstroi a ordem: depois do Close/Open o TBufDataset mantem o nome
      do indice mas o cursor fica num registro vazio }
    if indice <> '' then
    begin
      ds.IndexFieldNames := '';
      ds.IndexFieldNames := indice;
      ds.First;
    end;
  finally
    defs.Free;
  end;
end;

procedure GravaXML(ds: TBufDataset; const arquivo: string);
var
  temp: string;
  fs: TFileStream;
  escritor: TXMLDatapacketReaderCDS;
begin
  temp := arquivo + '.tmp';
  fs := TFileStream.Create(temp, fmCreate);
  try
    try
      escritor := TXMLDatapacketReaderCDS.Create(ds, fs);
      try
        ds.GetDatasetPacket(escritor);
      finally
        escritor.Free;
      end;
    finally
      fs.Free;
    end;
  except
    DeleteFile(temp);
    raise;
  end;
  if not RenameFile(temp, arquivo) then
  begin
    { sistemas em que o rename nao substitui o destino }
    DeleteFile(arquivo);
    if not RenameFile(temp, arquivo) then
      raise EInOutError.CreateFmt('Não foi possível gravar o arquivo %s.', [arquivo]);
  end;
end;

end.
