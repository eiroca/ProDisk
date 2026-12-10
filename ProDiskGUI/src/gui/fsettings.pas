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
  UGuiConfig;

type

  { TfmSettings }

  TfmSettings = class(TForm)
    btnCancel: TButton;
    btnDefaults: TButton;
    btnOK: TButton;
    cbDirColor: TColorButton;
    cbFileColor: TColorButton;
    lblDirColor: TLabel;
    lblFileColor: TLabel;
    lblNote: TLabel;
    procedure btnDefaultsClick(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    procedure LoadColors;
  public
  end;

var
  fmSettings: TfmSettings;

implementation

{$R *.lfm}

{ TfmSettings }

procedure TfmSettings.FormCreate(Sender: TObject);
begin
  LoadColors;
end;

procedure TfmSettings.LoadColors;
begin
  cbDirColor.ButtonColor := DirectoryColor;
  cbFileColor.ButtonColor := FileColor;
end;

procedure TfmSettings.btnDefaultsClick(Sender: TObject);
begin
  DefaultGuiConfig;
  LoadColors;
end;

procedure TfmSettings.btnOKClick(Sender: TObject);
begin
  DirectoryColor := cbDirColor.ButtonColor;
  FileColor := cbFileColor.ButtonColor;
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
