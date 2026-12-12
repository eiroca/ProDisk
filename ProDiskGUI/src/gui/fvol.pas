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
  ExtCtrls, LCLType, Menus, FileSys, ProDos, ProDosFS;

type

  { TfmVol }

  TfmVol = class(TForm)
    btnDelete: TButton;
    btnExport: TButton;
    btnImport: TButton;
    btnImportDir: TButton;
    btnInfo: TButton;
    btnNewFolder: TButton;
    btnRefresh: TButton;
    btnRename: TButton;
    btnUp: TButton;
    btnView: TButton;
    ddExport: TSelectDirectoryDialog;
    ddImport: TSelectDirectoryDialog;
    lvDir: TListView;
    miDelete: TMenuItem;
    miExport: TMenuItem;
    miExportAll: TMenuItem;
    miImport: TMenuItem;
    miImportDir: TMenuItem;
    miInfo: TMenuItem;
    miNewFolder: TMenuItem;
    miOpen: TMenuItem;
    miRefresh: TMenuItem;
    miRename: TMenuItem;
    miSep1: TMenuItem;
    miSep2: TMenuItem;
    miSep3: TMenuItem;
    miSep4: TMenuItem;
    miView: TMenuItem;
    odImport: TOpenDialog;
    pnlNav: TPanel;
    pmDir: TPopupMenu;
    sbStatus: TStatusBar;
    sdExport: TSaveDialog;
    procedure btnDeleteClick(Sender: TObject);
    procedure btnExportClick(Sender: TObject);
    procedure btnImportClick(Sender: TObject);
    procedure btnImportDirClick(Sender: TObject);
    procedure btnInfoClick(Sender: TObject);
    procedure btnNewFolderClick(Sender: TObject);
    procedure btnRefreshClick(Sender: TObject);
    procedure btnRenameClick(Sender: TObject);
    procedure btnUpClick(Sender: TObject);
    procedure btnViewClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure lvDirCustomDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
      var DefaultDraw: boolean);
    procedure lvDirCompare(Sender: TObject; Item1, Item2: TListItem; Data: integer; var Compare: integer);
    procedure lvDirDblClick(Sender: TObject);
    procedure lvDirKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure miExportAllClick(Sender: TObject);
  private
    FVolume: TProDosVolume;
    FDirBlk: uint16;
    function AddEntry(Itm: PProDosItem): boolean;
    function CurrentPath: string;
    function SelectedName: string;
    procedure GoUp(ADirBlk: uint16);
    procedure LoadDir(ADirBlk: uint16);
    procedure OpenSelected;
    procedure Reload;
    procedure ShowEntryInfo;
    procedure ShowFileContents;
    procedure ShowInfo(const ATitle, AText: string);
    procedure ShowVolumeInfo;
  public
    procedure ApplySettings;
    procedure SetVolume(AVolume: TProDosVolume);
  end;

implementation

uses
  FView, FInfo, FNameInput, UGuiConfig;

  {$R *.lfm}

function AccessText(Access: byte): string;
begin
  Result := '';
  if (Access and af_Read) <> 0 then begin
    Result := Result + 'R';
  end
  else begin
    Result := Result + '-';
  end;
  if (Access and af_Write) <> 0 then begin
    Result := Result + 'W';
  end
  else begin
    Result := Result + '-';
  end;
  if (Access and af_Modify) <> 0 then begin
    Result := Result + 'B';
  end
  else begin
    Result := Result + '-';
  end;
  if (Access and af_Rename) <> 0 then begin
    Result := Result + 'N';
  end
  else begin
    Result := Result + '-';
  end;
  if (Access and af_Delete) <> 0 then begin
    Result := Result + 'D';
  end
  else begin
    Result := Result + '-';
  end;
end;

function ItemAccess(Itm: PProDosItem): byte;
begin
  case (Itm^.KndLen and $F0) shr 4 of
    $F: begin
      Result := PProDosVolItem(Itm)^.Access;
    end;
    $E: begin
      Result := PProDosDirItem(Itm)^.Access;
    end;
    $D, 1..3: begin
      Result := PProDosFileItem(Itm)^.Access;
    end;
    else begin
      Result := 0;
    end;
  end;
end;

function ItemColumnText(Item: TListItem; Column: integer): string;
begin
  if Column = 0 then begin
    Result := Item.Caption;
  end
  else if (Column - 1) < Item.SubItems.Count then begin
    Result := Item.SubItems[Column - 1];
  end
  else begin
    Result := '';
  end;
end;

function ItemSortRank(Item: TListItem): integer;
begin
  Result := 2;
  if Item.SubItems.Count > 0 then begin
    if Item.SubItems[0] = 'Volume' then begin
      Result := 0;
    end
    else if Item.SubItems[0] = 'Up' then begin
      Result := 1;
    end;
  end;
end;

function ItemColumnValue(Item: TListItem; Column: integer): int64;
begin
  Result := StrToInt64Def(ItemColumnText(Item, Column), 0);
end;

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
      Li.SubItems.Add(AccessText(ItemAccess(Itm)));
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add(FormatProdosDate(PProDosVolItem(Itm)^.CreaDate));
      Li.SubItems.Add('');
      Li.SubItems.Add('');
    end;
    $E: begin
      Li.Caption := '..';
      Li.SubItems.Add('Up');
      Li.SubItems.Add(AccessText(ItemAccess(Itm)));
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add(FormatProdosDate(PProDosDirItem(Itm)^.CreaDate));
      Li.SubItems.Add('');
      Li.SubItems.Add('');
    end;
    $D: begin
      Li.Caption := ItemName;
      Li.SubItems.Add('DIR');
      Li.SubItems.Add(AccessText(ItemAccess(Itm)));
      Li.SubItems.Add(IntToStr(ProDosFileSizeOf(PProDosFileItem(Itm))));
      Li.SubItems.Add(IntToStr(PProDosFileItem(Itm)^.SizBlk));
      Li.SubItems.Add(FormatProdosDate(PProDosFileItem(Itm)^.CreaDate));
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.Data := Pointer(PtrUInt(PProDosFileItem(Itm)^.PosBlk));
      Result := True;
    end;
    1..3: begin
      Li.Caption := ItemName;
      Li.SubItems.Add(Knd2TypeText(PProDosFileItem(Itm)^.Kind));
      Li.SubItems.Add(AccessText(ItemAccess(Itm)));
      Li.SubItems.Add(IntToStr(ProDosFileSizeOf(PProDosFileItem(Itm))));
      Li.SubItems.Add(IntToStr(PProDosFileItem(Itm)^.SizBlk));
      Li.SubItems.Add(FormatProdosDate(PProDosFileItem(Itm)^.CreaDate));
      Li.SubItems.Add(FormatProdosDate(PProDosFileItem(Itm)^.ModiDate));
      Li.SubItems.Add(Format('$%.4x', [PProDosFileItem(Itm)^.AuxBit]));
      Result := True;
    end;
    else begin
      Li.Caption := ItemName;
      Li.SubItems.Add(Format('$%.2x', [Kind]));
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add('');
      Li.SubItems.Add('');
    end;
  end;
end;

procedure TfmVol.ApplySettings;
begin
  if FVolume <> nil then begin
    try
      Reload;
    except
    end;
  end;
  if lvDir <> nil then begin
    lvDir.Invalidate;
  end;
end;

procedure TfmVol.lvDirCompare(Sender: TObject; Item1, Item2: TListItem; Data: integer; var Compare: integer);
var
  Col, Rank1, Rank2: integer;
  S1, S2: string;
  N1, N2: int64;
begin
  Compare := 0;
  if (Item1 = nil) or (Item2 = nil) then begin
    exit;
  end;
  Rank1 := ItemSortRank(Item1);
  Rank2 := ItemSortRank(Item2);
  if Rank1 <> Rank2 then begin
    Compare := Rank1 - Rank2;
    exit;
  end;
  if Rank1 < 2 then begin
    exit;
  end;
  Col := lvDir.SortColumn;
  if Col < 0 then begin
    exit;
  end;
  if (Col = 3) or (Col = 4) or (Col = 7) then begin
    N1 := ItemColumnValue(Item1, Col);
    N2 := ItemColumnValue(Item2, Col);
    if N1 < N2 then begin
      Compare := -1;
    end
    else if N1 > N2 then begin
      Compare := 1;
    end;
  end
  else begin
    S1 := ItemColumnText(Item1, Col);
    S2 := ItemColumnText(Item2, Col);
    Compare := AnsiCompareText(S1, S2);
  end;
  if lvDir.SortDirection = sdDescending then begin
    Compare := -Compare;
  end;
end;

procedure TfmVol.lvDirCustomDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
  var DefaultDraw: boolean);
var
  R: TRect;
  Txt, KindText: string;
  C: TColor;
begin
  if (Item = nil) or (Item.SubItems.Count = 0) then begin
    exit;
  end;
  KindText := Item.SubItems[0];
  if KindText = 'DIR' then begin
    C := DirectoryColor;
  end
  else if (KindText = 'Volume') or (KindText = 'Up') then begin
    exit;
  end
  else begin
    C := FileColor;
  end;
  if cdsSelected in State then begin
    exit;
  end;
  DefaultDraw := False;
  Txt := Item.Caption;
  R := Item.DisplayRect(drLabel);
  WriteLn('CD ', Txt, ' rect=', R.Left, ',', R.Top, ',', R.Right, ',', R.Bottom,
    ' color=', ColorToString(C));
  Sender.Canvas.Font.Assign(Sender.Font);
  Sender.Canvas.Font.Color := C;
  Sender.Canvas.Brush.Style := bsClear;
  Sender.Canvas.TextRect(R, R.Left + 2,
    R.Top + (R.Height - Sender.Canvas.TextHeight(Txt)) div 2, Txt);
end;

function TfmVol.CurrentPath: string;
var
  Buf: TBlock;
  Blk: uint16;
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
    (* move back to the key block of this directory *)
    FVolume.ReadBlock(Blk, Buf);
    while PProDosChain(@Buf)^.PrvBlk <> 0 do begin
      Blk := PProDosChain(@Buf)^.PrvBlk;
      FVolume.ReadBlock(Blk, Buf);
    end;
    Kind := Buf.raw[4] shr 4;
    Result := '/' + ProDos.GetName(PProDosItem(@Buf.raw[4])) + Result;
    if Kind <> $E then begin
      break;
    end;
    Blk := PProDosDirItem(@Buf.raw[4])^.PrntBlk;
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
  First: boolean;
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
      First := True;
      Blk := Dir.DirBlk;
      Pos := 4;
      FVolume.ReadBlock(Blk, Buf);
      (* The first entry of a directory block is its header.  It is not
         included in NumItem, so it must also be shown for empty directories. *)
      while (Dir.Info.ItmLen > 0) and (First or (Count < Dir.Info.NumItem)) do begin
        if Pos + Dir.Info.ItmLen > BlockSize then begin
          Nxt := PProDosChain(@Buf)^.NxtBlk;
          if Nxt = 0 then begin
            break;
          end;
          Blk := Nxt;
          Pos := 4;
          FVolume.ReadBlock(Blk, Buf);
        end;
        Itm := @Buf.raw[Pos];
        First := False;
        Kind := (Itm^.KndLen and $F0) shr 4;
        if (Kind = $E) or (Kind = $F) then begin
          AddEntry(Itm);
        end
        else if Kind <> 0 then begin
          Inc(Count);
          if AddEntry(Itm) then begin
            Inc(Entries);
          end;
        end;
        Inc(Pos, Dir.Info.ItmLen);
      end;
      sbStatus.Panels[0].Text := CurrentPath;
      sbStatus.Panels[1].Text := Format('%d item(s)', [Entries]);
      sbStatus.Panels[2].Text := Format('%d blocks', [FVolume.VBM.TotalBlocks]);
      sbStatus.Panels[3].Text := Format('%d free', [FVolume.VBM.FreeBlocks]);
    finally
      Dir.Free;
    end;
  finally
    lvDir.Items.EndUpdate;
  end;
  if lvDir.SortColumn >= 0 then begin
    lvDir.Sort;
  end;
end;

procedure TfmVol.GoUp(ADirBlk: uint16);
var
  Buf: TBlock;
  Kind: byte;
  Blk, KeyBlk: uint16;
begin
  if FVolume = nil then begin
    exit;
  end;
  FVolume.ReadBlock(ADirBlk, Buf);
  Kind := Buf.asDir.items[1].asDir.KndLen shr 4;
  if Kind <> $E then begin
    exit;
  end;
  Blk := Buf.asDir.items[1].asDir.PrntBlk;
  KeyBlk := 0;
  while Blk <> 0 do begin
    KeyBlk := Blk;
    FVolume.ReadBlock(Blk, Buf);
    Blk := Buf.asDir.PrvBlk;
  end;
  if KeyBlk = 0 then begin
    exit;
  end;
  LoadDir(KeyBlk);
end;

function TfmVol.SelectedName: string;
var
  Li: TListItem;
begin
  Result := '';
  Li := lvDir.Selected;
  if Li = nil then begin
    exit;
  end;
  if (Li.Caption = '') or (Li.Caption = '..') then begin
    exit;
  end;
  if Li.Caption[1] = '/' then begin
    exit;
  end;
  Result := Li.Caption;
end;

procedure TfmVol.Reload;
begin
  LoadDir(FDirBlk);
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
      exit;
    end;
    ShowFileContents;
  end;
end;

procedure TfmVol.SetVolume(AVolume: TProDosVolume);
begin
  FVolume := AVolume;
  FDirBlk := FVolume.RootDirBlock;
  Caption := FVolume.Header.Name + ' - ' + ExtractFileName(FVolume.FilePath);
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

procedure TfmVol.btnRefreshClick(Sender: TObject);
begin
  if FVolume = nil then begin
    exit;
  end;
  try
    Reload;
  except
    on E: Exception do begin
      MessageDlg('Refresh', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnNewFolderClick(Sender: TObject);
var
  Nm: string;
  Dir: TProDosDirectory;
  Dlg: TfmNameInput;
begin
  if FVolume = nil then begin
    exit;
  end;
  Dlg := TfmNameInput.Create(nil);
  try
    Dlg.Configure('New folder', 'ProDOS name:', 'NEWDIR');
    if Dlg.ShowModal <> mrOk then begin
      exit;
    end;
    Nm := Dlg.Value;
  finally
    Dlg.Free;
  end;
  try
    Dir := TProDosDirectory.Create(FVolume, FDirBlk);
    try
      Dir.MkDir(Nm);
    finally
      Dir.Free;
    end;
    Reload;
  except
    on E: Exception do begin
      MessageDlg('New folder', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnImportClick(Sender: TObject);
var
  Dir: TProDosDirectory;
  i: integer;
begin
  if FVolume = nil then begin
    exit;
  end;
  if not odImport.Execute then begin
    exit;
  end;
  try
    Dir := TProDosDirectory.Create(FVolume, FDirBlk);
    try
      for i := 0 to odImport.Files.Count - 1 do begin
        Dir.ImportFile(odImport.Files[i]);
      end;
    finally
      Dir.Free;
    end;
    Reload;
  except
    on E: Exception do begin
      MessageDlg('Import files', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnImportDirClick(Sender: TObject);
var
  Dir: TProDosDirectory;
begin
  if FVolume = nil then begin
    exit;
  end;
  if not ddImport.Execute then begin
    exit;
  end;
  try
    Dir := TProDosDirectory.Create(FVolume, FDirBlk);
    try
      Dir.ImportFiles(ddImport.FileName);
    finally
      Dir.Free;
    end;
    Reload;
  except
    on E: Exception do begin
      MessageDlg('Import directory', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnExportClick(Sender: TObject);
var
  Nm: string;
  Dir: TProDosDirectory;
  Itm: TProDosItem;
  Kind: byte;
  SelDir: TProDosDirectory;
begin
  if FVolume = nil then begin
    exit;
  end;
  Nm := SelectedName;
  if Nm = '' then begin
    miExportAllClick(Sender);
    exit;
  end;
  try
    Dir := TProDosDirectory.Create(FVolume, FDirBlk);
    try
      if not Dir.FindItemByName(Nm, Itm) then begin
        raise EFSDirError.Create('Entry not found: ' + Nm);
      end;
      Kind := (Itm.KndLen and $F0) shr 4;
      if (Kind < 1) or (Kind > 3) then begin
        if ddExport.Execute then begin
          SelDir := TProDosDirectory.Create(FVolume, PProDosFileItem(@Itm)^.PosBlk);
          try
            SelDir.ExportDir(ddExport.FileName);
          finally
            SelDir.Free;
          end;
        end;
        exit;
      end;
      sdExport.FileName := LocalName(PProDosFileItem(@Itm));
      if sdExport.Execute then begin
        Dir.ExportFile(Itm, sdExport.FileName);
      end;
    finally
      Dir.Free;
    end;
  except
    on E: Exception do begin
      MessageDlg('Export', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.miExportAllClick(Sender: TObject);
var
  Dir: TProDosDirectory;
begin
  if FVolume = nil then begin
    exit;
  end;
  if not ddExport.Execute then begin
    exit;
  end;
  try
    Dir := TProDosDirectory.Create(FVolume, FDirBlk);
    try
      Dir.ExportDir(ddExport.FileName);
    finally
      Dir.Free;
    end;
    MessageDlg('Export completed',
      'Files exported to' + LineEnding + ddExport.FileName,
      mtInformation, [mbOK], 0);
  except
    on E: Exception do begin
      MessageDlg('Export', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnDeleteClick(Sender: TObject);
var
  Nm: string;
  Dir: TProDosDirectory;
begin
  if FVolume = nil then begin
    exit;
  end;
  Nm := SelectedName;
  if Nm = '' then begin
    MessageDlg('Delete', 'Select a file or directory first.', mtInformation,
      [mbOK], 0);
    exit;
  end;
  if MessageDlg('Delete', 'Delete "' + Nm + '"?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then begin
    exit;
  end;
  try
    Dir := TProDosDirectory.Create(FVolume, FDirBlk);
    try
      Dir.DeleteItem(Nm);
    finally
      Dir.Free;
    end;
    Reload;
  except
    on E: Exception do begin
      MessageDlg('Delete', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnRenameClick(Sender: TObject);
var
  OldNm, NewNm: string;
  Dir: TProDosDirectory;
  Dlg: TfmNameInput;
begin
  if FVolume = nil then begin
    exit;
  end;
  OldNm := SelectedName;
  if OldNm = '' then begin
    MessageDlg('Rename', 'Select a file or directory first.', mtInformation,
      [mbOK], 0);
    exit;
  end;
  Dlg := TfmNameInput.Create(nil);
  try
    Dlg.Configure('Rename', 'New ProDOS name:', OldNm);
    if Dlg.ShowModal <> mrOk then begin
      exit;
    end;
    NewNm := Dlg.Value;
  finally
    Dlg.Free;
  end;
  try
    Dir := TProDosDirectory.Create(FVolume, FDirBlk);
    try
      Dir.RenameItem(OldNm, NewNm);
    finally
      Dir.Free;
    end;
    Reload;
  except
    on E: Exception do begin
      MessageDlg('Rename', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.btnInfoClick(Sender: TObject);
begin
  if FVolume = nil then begin
    exit;
  end;
  try
    ShowEntryInfo;
  except
    on E: Exception do begin
      MessageDlg('Info', E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TfmVol.ShowInfo(const ATitle, AText: string);
var
  Dlg: TfmInfo;
begin
  Dlg := TfmInfo.Create(nil);
  try
    Dlg.SetContent(ATitle, AText);
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

procedure TfmVol.ShowVolumeInfo;
var
  S: string;
begin
  with FVolume.Header.Info do begin
    S := Format('Volume: /%s' + LineEnding + 'Created: %s' + LineEnding + 'Total blocks: %d' +
      LineEnding + 'Free blocks: %d' + LineEnding + 'Used blocks: %d' + LineEnding + 'Bitmap block: %d' +
      LineEnding + 'Directory items: %d', [FVolume.Header.Name, FormatProdosDate(CreaDate), TotalBlk,
      FVolume.VBM.FreeBlocks, TotalBlk - FVolume.VBM.FreeBlocks, VBMBlk, NumItem]);
  end;
  ShowInfo('Volume information', S);
end;

procedure TfmVol.ShowEntryInfo;
var
  Nm: string;
  Dir: TProDosDirectory;
  Itm: TProDosItem;
  Kind: byte;
  S: string;
  SubBuf: TBlock;
  SubInfo: TProDosDirItem;
begin
  if FVolume = nil then begin
    exit;
  end;
  Nm := SelectedName;
  if Nm = '' then begin
    ShowVolumeInfo;
    exit;
  end;
  Dir := TProDosDirectory.Create(FVolume, FDirBlk);
  try
    if not Dir.FindItemByName(Nm, Itm) then begin
      raise EFSDirError.Create('Entry not found: ' + Nm);
    end;
    Kind := (Itm.KndLen and $F0) shr 4;
    if (Kind >= 1) and (Kind <= 3) then begin
      with PProDosFileItem(@Itm)^ do begin
        S := Format('Name: %s' + LineEnding + 'Type: %s' + LineEnding + 'Description: %s' +
          LineEnding + 'Mode: %s' + LineEnding + 'Size: %d bytes' + LineEnding + 'Blocks: %d' +
          LineEnding + 'Created: %s' + LineEnding + 'Modified: %s' + LineEnding + 'Access: $%.2x' +
          LineEnding + 'Auxiliary: $%.4x', [ProDos.GetName(@Itm), Knd2TypeText(PProDosFileItem(@Itm)^.Kind),
          Knd2Description(PProDosFileItem(@Itm)^.Kind), Knd2Mode(PProDosFileItem(@Itm)^.Kind),
          ProDosFileSizeOf(@Itm), SizBlk, FormatProdosDate(CreaDate), FormatProdosDate(ModiDate), Access, AuxBit]);
      end;
    end
    else if Kind = $D then begin
      FVolume.ReadBlock(PProDosFileItem(@Itm)^.PosBlk, SubBuf);
      SubInfo := PProDosDirItem(@SubBuf.raw[4])^;
      S := Format('Name: %s' + LineEnding + 'Type: Directory' + LineEnding + 'Entries: %d' +
        LineEnding + 'Created: %s' + LineEnding + 'Access: $%.2x', [ProDos.GetName(@Itm), SubInfo.NumItem,
        FormatProdosDate(SubInfo.CreaDate), SubInfo.Access]);
    end
    else begin
      S := Format('Name: %s' + LineEnding + 'Kind: $%.2x', [ProDos.GetName(@Itm), Kind]);
    end;
    ShowInfo('Entry information', S);
  finally
    Dir.Free;
  end;
end;

procedure TfmVol.ShowFileContents;
const
  MaxView = 256 * 1024;
var
  Nm: string;
  Dir: TProDosDirectory;
  Itm: TProDosItem;
  F: TProDosFile;
  Fk, n, i, j: integer;
  FSize: longint;
  Data: TBytes;
  ViewText, S: string;
  Viewer: TfmView;
begin
  if FVolume = nil then begin
    exit;
  end;
  Nm := SelectedName;
  if Nm = '' then begin
    ShowVolumeInfo;
    exit;
  end;
  ViewText := '';
  Dir := TProDosDirectory.Create(FVolume, FDirBlk);
  try
    if not Dir.FindItemByName(Nm, Itm) then begin
      raise EFSDirError.Create('Entry not found: ' + Nm);
    end;
    Fk := (Itm.KndLen and $F0) shr 4;
    if (Fk < 1) or (Fk > 3) then begin
      ShowEntryInfo;
      exit;
    end;
    F := TProDosFile.Create(Dir, PProDosFileItem(@Itm)^);
    try
      F.Open;
      FSize := F.FileSize;
      n := FSize;
      if n > MaxView then begin
        n := MaxView;
      end;
      SetLength(Data, n);
      if n > 0 then begin
        F.Read(Data[0], n);
      end;
      if PProDosFileItem(@Itm)^.Kind = $04 then begin
        for i := 0 to n - 1 do begin
          case Data[i] of
            9, 10, 13: begin
              ViewText := ViewText + Chr(Data[i]);
            end;
            32..126: begin
              ViewText := ViewText + Chr(Data[i]);
            end;
            else begin
              ViewText := ViewText + '.';
            end;
          end;
        end;
      end
      else begin
        i := 0;
        while i < n do begin
          S := Format('%.6x  ', [i]);
          for j := 0 to 15 do begin
            if i + j < n then begin
              S := S + Format('%.2x ', [Data[i + j]]);
            end
            else begin
              S := S + '   ';
            end;
            if j = 7 then begin
              S := S + ' ';
            end;
          end;
          S := S + ' |';
          for j := 0 to 15 do begin
            if i + j < n then begin
              if (Data[i + j] >= 32) and (Data[i + j] <= 126) then begin
                S := S + Chr(Data[i + j]);
              end
              else begin
                S := S + '.';
              end;
            end;
          end;
          S := S + '|';
          ViewText := ViewText + S + LineEnding;
          Inc(i, 16);
        end;
      end;
      if FSize > MaxView then begin
        ViewText := ViewText + LineEnding + '[File truncated to ' + IntToStr(MaxView) + ' of ' +
          IntToStr(FSize) + ' bytes]';
      end;
      F.Close;
    finally
      F.Free;
    end;
  finally
    Dir.Free;
  end;

  Viewer := TfmView.Create(nil);
  try
    Viewer.SetContent(Nm + ' - ' + FVolume.Header.Name, ViewText);
    Viewer.ShowModal;
  finally
    Viewer.Free;
  end;
end;

procedure TfmVol.btnViewClick(Sender: TObject);
begin
  ShowFileContents;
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
    VK_DELETE: begin
      btnDeleteClick(nil);
    end;
    VK_F2: begin
      btnRenameClick(nil);
    end;
    VK_F3: begin
      ShowFileContents;
    end;
    VK_F5: begin
      btnRefreshClick(nil);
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
