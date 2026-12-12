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
  FAboutGPL, FVol, FNewImage, FSettings, UGuiConfig, ProDosFS;

type

  { TfmMain }

  TfmMain = class(TForm)
    Exit1: TMenuItem;
    File1: TMenuItem;
    miAbout: TMenuItem;
    miNew: TMenuItem;
    miOpen: TMenuItem;
    miSettings: TMenuItem;
    mMain: TMainMenu;
    N1: TMenuItem;
    N2: TMenuItem;
    odHDV: TOpenDialog;
    procedure Exit1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure miAboutClick(Sender: TObject);
    procedure miNewClick(Sender: TObject);
    procedure miOpenClick(Sender: TObject);
    procedure miSettingsClick(Sender: TObject);
  private
    procedure ShowVolume(AVol: TProDosVolume);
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
  LoadGuiConfig;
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
  Dlg: TfmNewImage;
  Vol: TProDosVolume;
  size: integer;
begin
  Dlg := TfmNewImage.Create(nil);
  try
    if Dlg.ShowModal <> mrOk then begin
      exit;
    end;
    (* ProDOS stores the block count in 16 bits: 0..65535, where $FFFF means
       65536 (32 MiB).  TProDosVolume.Init handles that translation. *)
    Vol := TProDosVolume.Create;
    try
      size := Dlg.Blocks - 1;
      if (size >= 0) and (size <= $FFFF) then begin
        Vol.FilePath := Dlg.ImageFile;
        Vol.Init(size);
        Vol.Header.Rename(Dlg.VolumeName);
        Vol.Close;
        Vol.Open;
      end;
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

procedure TfmMain.miSettingsClick(Sender: TObject);
var
  Dlg: TfmSettings;
  i: integer;
begin
  Dlg := TfmSettings.Create(nil);
  try
    if Dlg.ShowModal = mrOk then begin
      for i := 0 to Screen.FormCount - 1 do begin
        if Screen.Forms[i] is TfmVol then begin
          TfmVol(Screen.Forms[i]).ApplySettings;
        end;
      end;
    end;
  finally
    Dlg.Free;
  end;
end;

end.
