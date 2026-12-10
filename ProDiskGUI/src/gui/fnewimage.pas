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
unit FNewImage;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ProDos;

type

  { TfmNewImage }

  TfmNewImage = class(TForm)
    btnBrowse: TButton;
    btnCancel: TButton;
    btnOK: TButton;
    edtBlocks: TEdit;
    edtFile: TEdit;
    edtVolume: TEdit;
    lblBlocks: TLabel;
    lblFile: TLabel;
    lblVolume: TLabel;
    sdImage: TSaveDialog;
    procedure btnBrowseClick(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
  private
    function GetBlocks: integer;
    function GetImageFile: string;
    function GetVolumeName: string;
  public
    property ImageFile: string read GetImageFile;
    property Blocks: integer read GetBlocks;
    property VolumeName: string read GetVolumeName;
  end;

var
  fmNewImage: TfmNewImage;

implementation

{$R *.lfm}

{ TfmNewImage }

procedure TfmNewImage.btnBrowseClick(Sender: TObject);
begin
  sdImage.FileName := Trim(edtFile.Text);
  if sdImage.Execute then begin
    edtFile.Text := sdImage.FileName;
  end;
end;

procedure TfmNewImage.btnOKClick(Sender: TObject);
var
  BlkCount: integer;
  VolName: string;
begin
  if Trim(edtFile.Text) = '' then begin
    MessageDlg('New image', 'Choose an image file name.',
      mtError, [mbOK], 0);
    edtFile.SetFocus;
    exit;
  end;
  if not TryStrToInt(Trim(edtBlocks.Text), BlkCount) or (BlkCount <= 0) or (BlkCount > $FFFF) then begin
    MessageDlg('New image', 'Invalid number of blocks: ' + edtBlocks.Text,
      mtError, [mbOK], 0);
    edtBlocks.SetFocus;
    exit;
  end;
  VolName := UpperCase(Trim(edtVolume.Text));
  if not ValidName(VolName) then begin
    MessageDlg('New image', 'Invalid ProDOS volume name: ' + VolName,
      mtError, [mbOK], 0);
    edtVolume.SetFocus;
    exit;
  end;
  ModalResult := mrOk;
end;

function TfmNewImage.GetBlocks: integer;
begin
  if not TryStrToInt(Trim(edtBlocks.Text), Result) then begin
    Result := 0;
  end;
end;

function TfmNewImage.GetImageFile: string;
begin
  Result := Trim(edtFile.Text);
end;

function TfmNewImage.GetVolumeName: string;
begin
  Result := UpperCase(Trim(edtVolume.Text));
end;

end.
