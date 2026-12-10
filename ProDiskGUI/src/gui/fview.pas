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
unit FView;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls;

type

  { TfmView }

  TfmView = class(TForm)
    btnClose: TButton;
    Memo: TMemo;
    pnlBottom: TPanel;
    procedure FormCreate(Sender: TObject);
  private

  public
    procedure SetContent(const ATitle, AText: string);
  end;

var
  fmView: TfmView;

implementation

{$R *.lfm}

{ TfmView }

procedure TfmView.FormCreate(Sender: TObject);
begin
  Caption := 'View';
end;

procedure TfmView.SetContent(const ATitle, AText: string);
begin
  Caption := ATitle;
  Memo.Lines.Text := AText;
  Memo.SelStart := 0;
  Memo.SelLength := 0;
end;

end.
