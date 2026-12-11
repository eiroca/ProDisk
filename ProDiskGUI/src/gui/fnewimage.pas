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
    cbSize: TComboBox;
    edtBlocks: TEdit;
    edtFile: TEdit;
    edtVolume: TEdit;
    lblBlocks: TLabel;
    lblFile: TLabel;
    lblSize: TLabel;
    lblVolume: TLabel;
    sdImage: TSaveDialog;
    procedure btnBrowseClick(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure cbSizeChange(Sender: TObject);
    procedure edtBlocksChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    FUpdating: boolean;
    function GetBlocks: integer;
    function GetImageFile: string;
    function GetVolumeName: string;
    function IndexOfBlocks(BlkCount: integer): integer;
    procedure SyncSizeCombo;
    procedure UpdateSizeLabel;
    function FormatDiskSize(BlkCount: integer): string;
  public
    property ImageFile: string read GetImageFile;
    property Blocks: integer read GetBlocks;
    property VolumeName: string read GetVolumeName;
  end;

var
  fmNewImage: TfmNewImage;

implementation

{$R *.lfm}

const
  MinImageBlocks = 1;
  MaxImageBlocks = 65536;
  ImageSizeBlocks: array of integer = (280, 1600, 65536);

  { TfmNewImage }

procedure TfmNewImage.btnBrowseClick(Sender: TObject);
begin
  sdImage.FileName := Trim(edtFile.Text);
  if sdImage.Execute then begin
    edtFile.Text := sdImage.FileName;
  end;
end;

procedure TfmNewImage.cbSizeChange(Sender: TObject);
var
  Idx: integer;
begin
  if FUpdating then begin
    exit;
  end;
  Idx := cbSize.ItemIndex;
  if (Idx < Low(ImageSizeBlocks)) or (Idx > High(ImageSizeBlocks)) then begin
    exit;
  end;
  FUpdating := True;
  try
    edtBlocks.Text := IntToStr(ImageSizeBlocks[Idx]);
  finally
    FUpdating := False;
  end;
  UpdateSizeLabel;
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
  if not TryStrToInt(Trim(edtBlocks.Text), BlkCount) or (BlkCount < MinImageBlocks) or (BlkCount > MaxImageBlocks) then begin
    MessageDlg('New image', 'Invalid number of blocks: ' + edtBlocks.Text, mtError, [mbOK], 0);
    edtBlocks.SetFocus;
    exit;
  end;
  VolName := UpperCase(Trim(edtVolume.Text));
  if not ValidName(VolName) then begin
    MessageDlg('New image', 'Invalid ProDOS volume name: ' + VolName, mtError, [mbOK], 0);
    edtVolume.SetFocus;
    exit;
  end;
  ModalResult := mrOk;
end;

procedure TfmNewImage.edtBlocksChange(Sender: TObject);
begin
  UpdateSizeLabel;
  if FUpdating then begin
    exit;
  end;
  FUpdating := True;
  try
    SyncSizeCombo;
  finally
    FUpdating := False;
  end;
end;

procedure TfmNewImage.FormCreate(Sender: TObject);
var
  i: integer;
begin
  cbSize.Items.Clear;
  for i := Low(ImageSizeBlocks) to High(ImageSizeBlocks) do begin
    cbSize.Items.add(FormatDiskSize(ImageSizeBlocks[i]));
  end;
  UpdateSizeLabel;
  SyncSizeCombo;
end;

procedure TfmNewImage.SyncSizeCombo;
begin
  cbSize.ItemIndex := IndexOfBlocks(GetBlocks);
end;

function TfmNewImage.IndexOfBlocks(BlkCount: integer): integer;
var
  i: integer;
begin
  for i := Low(ImageSizeBlocks) to High(ImageSizeBlocks) do begin
    if ImageSizeBlocks[i] = BlkCount then begin
      Result := i;
      exit;
    end;
  end;
  Result := -1;
end;

function TfmNewImage.FormatDiskSize(BlkCount: integer): string;
var
  SizeKiB: double;
begin
  SizeKiB := BlkCount * 512 / 1024;
  if SizeKiB >= 1024 then begin
    Result := FormatFloat('0.#', SizeKiB / 1024) + ' MiB';
  end
  else begin
    Result := FormatFloat('0.#', SizeKiB) + ' KiB';
  end;
end;

procedure TfmNewImage.UpdateSizeLabel;
var
  BlkCount: integer;
begin
  if not TryStrToInt(Trim(edtBlocks.Text), BlkCount) or (BlkCount < MinImageBlocks) then begin
    lblSize.Caption := '';
    exit;
  end;
  lblSize.Caption := FormatDiskSize(BlkCount);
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
