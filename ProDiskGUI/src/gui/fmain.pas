(* GPL > 3.0
Copyright (C) 1996-2026 eIrOcA Enrico Croce & Simona Burzio

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>.
*)
(*
 @author(Enrico Croce)
*)
unit FMain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Menus,
  FAboutGPL, FVol, ProDos, ProDosFS;

type

  { TfmMain }

  TfmMain = class(TForm)
    Exit1: TMenuItem;
    File1: TMenuItem;
    miAbout: TMenuItem;
    miNew: TMenuItem;
    miOpen: TMenuItem;
    mMain: TMainMenu;
    N1: TMenuItem;
    N2: TMenuItem;
    odHDV: TOpenDialog;
    procedure Exit1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure miAboutClick(Sender: TObject);
    procedure miNewClick(Sender: TObject);
    procedure miOpenClick(Sender: TObject);
  private
    procedure ShowVolume(AVol: TProDosVolume);
  public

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

procedure TfmMain.ShowVolume(AVol: TProDosVolume);
var
  Child: TfmVol;
begin
  try
    Child := TfmVol.Create(Application);
  except
    on E: Exception do begin
      try
        AVol.Close;
      except
      end;
      AVol.Free;
      MessageDlg('Cannot create window', E.Message, mtError, [mbOK], 0);
      exit;
    end;
  end;
  Child.SetVolume(AVol);
  Child.Show;
end;

procedure TfmMain.miOpenClick(Sender: TObject);
var
  Vol: TProDosVolume;
begin
  if not odHDV.Execute then begin
    exit;
  end;
  Vol := TProDosVolume.Create;
  try
    Vol.FilePath := odHDV.FileName;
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
  ShowVolume(Vol);
end;

procedure TfmMain.miNewClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Vol: TProDosVolume;
  Blocks: integer;
  BlocksStr, VolName: string;
begin
  Dlg := TSaveDialog.Create(nil);
  try
    Dlg.Title := 'New ProDOS image';
    Dlg.Filter := 'ProDOS disk images|*.hdv;*.po|All files (*.*)|*.*';
    Dlg.DefaultExt := 'hdv';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt, ofEnableSizing];
    if not Dlg.Execute then begin
      exit;
    end;
    BlocksStr := '280';
    if not InputQuery('New image', 'Number of 512-byte blocks (280=140K, 1600=800K):', BlocksStr) then begin
      exit;
    end;
    if not TryStrToInt(BlocksStr, Blocks) then begin
      MessageDlg('New image', 'Invalid number of blocks: ' + BlocksStr,
        mtError, [mbOK], 0);
      exit;
    end;
    VolName := 'NEWDISK';
    if InputQuery('New image', 'Volume name:', VolName) then begin
      VolName := UpperCase(Trim(VolName));
    end
    else begin
      VolName := 'NEWDISK';
    end;
    if not ValidName(VolName) then begin
      MessageDlg('New image', 'Invalid ProDOS volume name: ' + VolName,
        mtError, [mbOK], 0);
      exit;
    end;
    Vol := TProDosVolume.Create;
    try
      Vol.FilePath := Dlg.FileName;
      Vol.Init(Blocks);
      Vol.Header.Rename(VolName);
      Vol.Close;
      Vol.Open;
    except
      on E: Exception do begin
        try
          Vol.Close;
        except
        end;
        Vol.Free;
        MessageDlg('Cannot create image', E.Message, mtError, [mbOK], 0);
        exit;
      end;
    end;
    ShowVolume(Vol);
  finally
    Dlg.Free;
  end;
end;

end.
