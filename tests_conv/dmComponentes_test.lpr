program dmComponentes_test;
{$mode objfpc}{$H+}

uses
  SysUtils, Interfaces, Forms, DB, BufDataset, sqldb, sqlite3conn,
  dmComponentes, fmStubs;

procedure PreparaBanco(const Arquivo: string);
var
  C: TSQLite3Connection; T: TSQLTransaction; Q: TSQLQuery;
begin
  if FileExists(Arquivo) then DeleteFile(Arquivo);
  C := TSQLite3Connection.Create(nil);
  T := TSQLTransaction.Create(nil);
  C.Transaction := T; T.Database := C;
  C.DatabaseName := Arquivo; C.LoginPrompt := False; C.Open;
  Q := TSQLQuery.Create(nil); Q.Database := C; Q.Transaction := T;
  Q.SQL.Add('CREATE TABLE MUSICAS (ID INTEGER PRIMARY KEY, NOME TEXT, ALBUM INTEGER, URL TEXT, URL_INSTRUMENTAL TEXT)');
  Q.ExecSQL;
  Q.SQL.Clear;
  Q.SQL.Add('INSERT INTO MUSICAS (ID,NOME) VALUES (1,''Cancao Teste'')');
  Q.ExecSQL;
  T.Commit;
  Q.Free; C.Close; C.Free; T.Free;
end;

var
  Conn: TSQLite3Connection;
begin
  PreparaBanco('/tmp/opencode/sqltest/smoke.db');

  DM := TDM.Create(nil);
  DM.ADO.DatabaseName := '/tmp/opencode/sqltest/smoke.db';
  DM.ADO.Open;

  DM.qrSELECT_MAX_MUSICA.Open;
  Writeln('qrSELECT_MAX_MUSICA MAX_ID = ', DM.qrSELECT_MAX_MUSICA.FieldByName('MAX_ID').AsInteger);
  DM.qrSELECT_MAX_MUSICA.Close;

  Writeln('cdsFavoritos fielddefs = ', DM.cdsFavoritos.FieldDefs.Count);
  Writeln('cdsMonitores fielddefs = ', DM.cdsMonitores.FieldDefs.Count);

  fmIndex.dir_dados := '/tmp/opencode/sqltest/';
  DM.cdsFavoritos.Append;
  DM.cdsFavoritos.FieldByName('ID').AsString := 'x1';
  DM.cdsFavoritos.FieldByName('NOME').AsString := 'Favorito Teste';
  DM.cdsFavoritos.Post;
  DM.cdsFavoritos.SaveToFile('/tmp/opencode/sqltest/favoritos.xml', dfXML);
  DM.cdsFavoritos.Close;
  DM.cdsFavoritos.LoadFromFile('/tmp/opencode/sqltest/favoritos.xml');
  Writeln('cdsFavoritos apos reload = ', DM.cdsFavoritos.RecordCount);

  Writeln('dmComponentes carregado ok');

  DM.ADO.Close;
  DM.Free;
  Writeln('fim');
end.
