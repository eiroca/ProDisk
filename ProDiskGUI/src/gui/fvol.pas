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
unit FVol;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ComCtrls, StdCtrls,
  ExtCtrls, LCLType, ProDos, ProDosFS;

type

  { TfmVol }

  TfmVol = class(TForm)
    btnUp: TButton;
    lvDir: TListView;
    pnlNav: TPanel;
    sbStatus: TStatusBar;
    procedure btnUpClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure lvDirDblClick(Sender: TObject);
    procedure lvDirKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
  private
    FVolume: TProDosVolume;
    FDirBlk: uint16;
    FPathBlocks: TList;
    FPathNames: TStringList;
    function AddEntry(Itm: PProDosItem): boolean;
    function CurrentPath: string;
    procedure GoUp(ADirBlk: uint16);
    procedure LoadDir(ADirBlk: uint16);
    procedure OpenSelected;
  public
    procedure SetVolume(AVolume: TProDosVolume);
  end;

implementation

{$R *.lfm}

function TfmVol.AddEntry(Itm: PProDosItem): boolean;
var
  Li: TListItem;
  Kind: byte;
  ItemName: string;
begin
  Result := False;
  Kind := (Itm^.KndLen and $F0) shr 4;
  if Kind = 0 then begin
    exit;
  end;
  ItemName := ProDos.GetName(Itm);
  Li := lvDir.Items.Add;
  Li.Data := nil;
  case Kind of
    $F: begin
      Li.Caption := '/' + ItemName;
      Li.SubItems.Add('Volume');
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add(FormatProdosDate(PProDosVolItem(Itm)^.CreaDate));
    end;
    $E: begin
      Li.Caption := '..';
      Li.SubItems.Add('Up');
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add(FormatProdosDate(PProDosDirItem(Itm)^.CreaDate));
    end;
    $D: begin
      Li.Caption := ItemName;
      Li.SubItems.Add('DIR');
      Li.SubItems.Add(IntToStr(ProdosFileSizeOf(PProDosFileItem(Itm))));
      Li.SubItems.Add(IntToStr(PProDosFileItem(Itm)^.SizBlk));
      Li.SubItems.Add(FormatProdosDate(PProDosFileItem(Itm)^.ModiDate));
      Li.Data := Pointer(PtrUInt(PProDosFileItem(Itm)^.PosBlk));
      Result := True;
    end;
    1..3: begin
      Li.Caption := ItemName;
      Li.SubItems.Add(Knd2Ext(PProDosFileItem(Itm)^.Kind));
      Li.SubItems.Add(IntToStr(ProdosFileSizeOf(PProDosFileItem(Itm))));
      Li.SubItems.Add(IntToStr(PProDosFileItem(Itm)^.SizBlk));
      Li.SubItems.Add(FormatProdosDate(PProDosFileItem(Itm)^.ModiDate));
      Result := True;
    end;
    else begin
      Li.Caption := ItemName;
      Li.SubItems.Add(Format('$%.2x', [Kind]));
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add('');
    end;
  end;
end;

function TfmVol.CurrentPath: string;
var
  Buf: TBlock;
  Blk, ParentBlk: uint16;
  Kind: byte;
  Guard: integer;
begin
  Result := '';
  if FVolume = nil then begin
    exit;
  end;
  Blk := FDirBlk;
  Guard := 0;
  while (Blk <> 0) and (Guard < 128) do begin
    Inc(Guard);
    FVolume.ReadBlock(Blk, Buf);
    Kind := Buf[4] shr 4;
    if Kind = $F then begin
      Result := '/' + ProDos.GetName(PProDosItem(@Buf[4])) + Result;
      break;
    end;
    if Kind <> $E then begin
      break;
    end;
    Result := '/' + ProDos.GetName(PProDosItem(@Buf[4])) + Result;
    ParentBlk := PProDosDirItem(@Buf[4])^.PrntBlk;
    if ParentBlk = Blk then begin
      break;
    end;
    Blk := ParentBlk;
  end;
end;

procedure TfmVol.LoadDir(ADirBlk: uint16);
var
  Dir: TProDosDirectory;
  Buf: TBlock;
  Itm: PProDosItem;
  Pos, Blk, Nxt: word;
  Count, Entries: integer;
  Kind: byte;
begin
  lvDir.Items.BeginUpdate;
  try
    lvDir.Items.Clear;
    if FVolume = nil then begin
      exit;
    end;
    FDirBlk := ADirBlk;
    Dir := TProDosDirectory.Create(FVolume, ADirBlk);
    try
      Count := 0;
      Entries := 0;
      Blk := Dir.DirBlk;
      Pos := 4;
      FVolume.ReadBlock(Blk, Buf);
      while (Dir.Info.ItmLen > 0) and (Count < Dir.Info.NumItem) do begin
        if Pos + Dir.Info.ItmLen > BlockSize then begin
          Nxt := PProDosChain(@Buf)^.NxtBlk;
          if Nxt = 0 then begin
            break;
          end;
          Blk := Nxt;
          Pos := 4;
          FVolume.ReadBlock(Blk, Buf);
        end;
        Itm := @Buf[Pos];
        Kind := (Itm^.KndLen and $F0) shr 4;
        if Kind <> 0 then begin
          Inc(Count);
          if AddEntry(Itm) then begin
            Inc(Entries);
          end;
        end;
        Inc(Pos, Dir.Info.ItmLen);
      end;
      sbStatus.Panels[0].Text := CurrentPath;
      sbStatus.Panels[1].Text := Format('%d item(s)', [Entries]);
      sbStatus.Panels[2].Text := Format('%d blocks', [FVolume.Header.Info.TotalBlk]);
    finally
      Dir.Free;
    end;
  finally
    lvDir.Items.EndUpdate;
  end;
end;

procedure TfmVol.GoUp(ADirBlk: uint16);
var
  Buf: TBlock;
  Dir: PDirBlock;
  Kind: byte;
  ParentBlk: uint16;
  Entry: PProDosDirItem;
begin
  if FVolume = nil then begin
    exit;
  end;
  Dir := @Buf;
  FVolume.ReadBlock(ADirBlk, Buf);
  Kind := Dir^.items[0].dir.KndLen shr 4;
  if Kind <> $E then begin
    exit;
  end;
  Entry := PProDosDirItem(@(Dir^.items[0]));
  ParentBlk := Entry^.PrntBlk;
  FVolume.ReadBlock(ParentBlk, Buf);
  while (Dir^.prvBlk <> 0) do begin
    ParentBlk := Dir^.prvBlk;
    FVolume.ReadBlock(ParentBlk, Buf);
  end;
  if (ParentBlk = 0) or (ParentBlk = FDirBlk) then begin
    exit;
  end;
  LoadDir(ParentBlk);
end;

procedure TfmVol.OpenSelected;
var
  Li: TListItem;
  Blk: uint16;
begin
  Li := lvDir.Selected;
  if Li = nil then begin
    exit;
  end;
  if Li.SubItems.Count > 0 then begin
    if (Li.SubItems[0] = 'Volume') or (Li.SubItems[0] = 'Up') then begin
      GoUp(FDirBlk);
      exit;
    end;
    if Li.SubItems[0] = 'DIR' then begin
      Blk := PtrUInt(Li.Data);
      if Blk <> 0 then begin
        LoadDir(Blk);
      end;
    end;
  end;
end;

procedure TfmVol.SetVolume(AVolume: TProDosVolume);
begin
  FVolume := AVolume;
  FDirBlk := FVolume.RootBlock;
  Caption := FVolume.Header.Name + ' - ' + ExtractFileName(FVolume.FileName);
  try
    LoadDir(FDirBlk);
  except
    on E: Exception do begin
      lvDir.Items.Clear;
      MessageDlg('Error reading directory', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnUpClick(Sender: TObject);
begin
  GoUp(FDirBlk);
end;

procedure TfmVol.lvDirDblClick(Sender: TObject);
begin
  OpenSelected;
end;

procedure TfmVol.lvDirKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
begin
  case Key of
    VK_RETURN: begin
      OpenSelected;
    end;
    VK_BACK: begin
      GoUp(FDirBlk);
    end;
  end;
end;

procedure TfmVol.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
end;

procedure TfmVol.FormDestroy(Sender: TObject);
begin
  if FVolume <> nil then begin
    try
      FVolume.Close;
    except
    end;
    FVolume.Free;
    FVolume := nil;
  end;
end;

end.
