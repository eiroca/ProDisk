unit FMain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Menus, StdCtrls,
  FAboutGPL, FVol, ProDos, ProDosFS;

type

  { TfmMain }

  TfmMain = class(TForm)
    Exit1: TMenuItem;
    File1: TMenuItem;
    miAbout: TMenuItem;
    miOpen: TMenuItem;
    mMain: TMainMenu;
    N1: TMenuItem;
    N2: TMenuItem;
    odHDV: TOpenDialog;
    procedure Exit1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure miAboutClick(Sender: TObject);
    procedure miOpenClick(Sender: TObject);
  private

  public

  end;

var
  fmMain: TfmMain;

implementation

{$R *.lfm}

{ TfmMain }

procedure TfmMain.Exit1Click(Sender: TObject);
begin
  Close;
end;

procedure TfmMain.FormCreate(Sender: TObject);
begin
  Caption := Application.Title;
end;

procedure TfmMain.miAboutClick(Sender: TObject);
begin
  AboutGPL(Application.Title);
end;

procedure TfmMain.miOpenClick(Sender: TObject);
var
  Vol: TProDosVolume;
  Child: TfmVol;
begin
  if not odHDV.Execute then begin
    exit;
  end;
  Vol := TProDosVolume.Create;
  try
    Vol.FileName := odHDV.FileName;
    Vol.Open;
  except
    on E: Exception do begin
      try
        Vol.Close;
      except
      end;
      Vol.Free;
      MessageDlg('Cannot open image', E.Message, mtError, [mbOK], 0);
      exit;
    end;
  end;
  try
    Child := TfmVol.Create(Application);
  except
    on E: Exception do begin
      try
        Vol.Close;
      except
      end;
      Vol.Free;
      MessageDlg('Cannot create window', E.Message, mtError, [mbOK], 0);
      exit;
    end;
  end;
  Child.SetVolume(Vol);
  Child.Show;
end;

end.
