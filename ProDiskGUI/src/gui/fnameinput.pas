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
unit FNameInput;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ProDos;

type

  { TfmNameInput }

  TfmNameInput = class(TForm)
    btnCancel: TButton;
    btnOK: TButton;
    edtName: TEdit;
    lblPrompt: TLabel;
    procedure btnOKClick(Sender: TObject);
  private
    function GetValue: string;
    procedure SetValue(const AValue: string);
  public
    procedure Configure(const ACaption, APrompt, ADefault: string);
    property Value: string read GetValue write SetValue;
  end;

var
  fmNameInput: TfmNameInput;

implementation

{$R *.lfm}

{ TfmNameInput }

procedure TfmNameInput.btnOKClick(Sender: TObject);
begin
  if not ValidName(UpperCase(Trim(edtName.Text))) then begin
    MessageDlg(Caption, 'Invalid ProDOS name: ' + edtName.Text,
      mtError, [mbOK], 0);
    edtName.SetFocus;
    exit;
  end;
  ModalResult := mrOk;
end;

procedure TfmNameInput.Configure(const ACaption, APrompt, ADefault: string);
begin
  Caption := ACaption;
  lblPrompt.Caption := APrompt;
  edtName.Text := ADefault;
  edtName.SelectAll;
end;

function TfmNameInput.GetValue: string;
begin
  Result := UpperCase(Trim(edtName.Text));
end;

procedure TfmNameInput.SetValue(const AValue: string);
begin
  edtName.Text := AValue;
end;

end.
