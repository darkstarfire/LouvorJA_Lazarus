unit fmCommon;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Controls, Forms, Dialogs, StdCtrls, ExtCtrls,
  DB, DBGrids, Grids, ComCtrls, Buttons, LCLType, Bass;

type
  // Common base classes and types for cross-unit references
  TBaseForm = class(TForm);
  TBaseDBGrid = class(TDBGrid);

  TMonitorInfo = record
    Left: Integer;
    Top: Integer;
    Width: Integer;
    Height: Integer;
  end;
  TMonitorInfoArray = array of TMonitorInfo;

  TParamItem = record
    Grupo: string;
    Param: string;
    Valor: string;
  end;

  // Common event types
  TSlideAction = (saPri, saUlt, saProx, saAnt, saProxGrava);
  TSlideType = (stCapa, stLetra, stMidia);

implementation

end.
