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
unit FSettings;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  UGuiConfig, ProDos;

type

  { TfmSettings }

  TfmSettings = class(TForm)
    btnCancel: TButton;
    btnDefaults: TButton;
    btnOK: TButton;
    cbDirColor: TColorButton;
    cbFileColor: TColorButton;
    cbPlatform: TComboBox;
    cbTypeDisplay: TComboBox;
    cbTypeExport: TComboBox;
    lblDirColor: TLabel;
    lblFileColor: TLabel;
    lblNote: TLabel;
    lblPlatform: TLabel;
    lblTypeDisplay: TLabel;
    lblTypeExport: TLabel;
    procedure btnDefaultsClick(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    procedure LoadSettings;
  public
  end;

var
  fmSettings: TfmSettings;

implementation

{$R *.lfm}

{ TfmSettings }

procedure TfmSettings.FormCreate(Sender: TObject);
begin
  LoadSettings;
end;

procedure TfmSettings.LoadSettings;
begin
  cbDirColor.ButtonColor := DirectoryColor;
  cbFileColor.ButtonColor := FileColor;
  cbPlatform.ItemIndex := Ord(ProDosPlatform);
  cbTypeDisplay.ItemIndex := Ord(ProDosTypeDisplay);
  cbTypeExport.ItemIndex := Ord(ProDosTypeExport);
end;

procedure TfmSettings.btnDefaultsClick(Sender: TObject);
begin
  DefaultGuiConfig;
  LoadSettings;
end;

procedure TfmSettings.btnOKClick(Sender: TObject);
begin
  DirectoryColor := cbDirColor.ButtonColor;
  FileColor := cbFileColor.ButtonColor;
  case cbPlatform.ItemIndex of
    0: begin
      ProDosPlatform := ppAll;
    end;
    1: begin
      ProDosPlatform := ppAppleII;
    end;
    2: begin
      ProDosPlatform := ppAppleIII;
    end;
    3: begin
      ProDosPlatform := ppAppleIIgs;
    end;
  end;
  if cbTypeDisplay.ItemIndex >= 0 then begin
    ProDosTypeDisplay := TProDosTypeFormat(cbTypeDisplay.ItemIndex);
  end;
  if cbTypeExport.ItemIndex >= 0 then begin
    ProDosTypeExport := TProDosTypeFormat(cbTypeExport.ItemIndex);
  end;
  try
    SaveGuiConfig;
  except
    on E: Exception do begin
      MessageDlg('Settings', 'Cannot save settings: ' + E.Message, mtWarning, [mbOK], 0);
    end;
  end;
  ModalResult := mrOk;
end;

end.
