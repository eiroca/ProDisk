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
    lvDir: TListView;
    pnlNav: TPanel;
    sbStatus: TStatusBar;
    procedure btnDeleteClick(Sender: TObject);
    procedure btnExportClick(Sender: TObject);
    procedure btnImportClick(Sender: TObject);
    procedure btnImportDirClick(Sender: TObject);
    procedure btnInfoClick(Sender: TObject);
    procedure btnNewFolderClick(Sender: TObject);
    procedure btnRefreshClick(Sender: TObject);
    procedure btnRenameClick(Sender: TObject);
    procedure btnUpClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure lvDirDblClick(Sender: TObject);
    procedure lvDirKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure miExportAllClick(Sender: TObject);
    procedure miViewClick(Sender: TObject);
  private
    FVolume: TProDosVolume;
    FDirBlk: uint16;
    FPopup: TPopupMenu;
    function AddEntry(Itm: PProDosItem): boolean;
    function CurrentPath: string;
    function SelectedName: string;
    procedure GoUp(ADirBlk: uint16);
    procedure LoadDir(ADirBlk: uint16);
    procedure OpenSelected;
    procedure Reload;
    procedure ShowEntryInfo;
    procedure ShowFileContents;
    procedure ShowVolumeInfo;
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
      Li.SubItems.Add(IntToStr(ProDosFileSizeOf(PProDosFileItem(Itm))));
      Li.SubItems.Add(IntToStr(PProDosFileItem(Itm)^.SizBlk));
      Li.SubItems.Add(FormatProdosDate(PProDosFileItem(Itm)^.ModiDate));
      Li.Data := Pointer(PtrUInt(PProDosFileItem(Itm)^.PosBlk));
      Result := True;
    end;
    1..3: begin
      Li.Caption := ItemName;
      Li.SubItems.Add(Knd2Ext(PProDosFileItem(Itm)^.Kind));
      Li.SubItems.Add(IntToStr(ProDosFileSizeOf(PProDosFileItem(Itm))));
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
        Itm := @Buf.raw[Pos];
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
      sbStatus.Panels[2].Text := Format('%d blocks', [FVolume.Header.Info.TotalBlk]);
      sbStatus.Panels[3].Text := Format('%d free', [FVolume.VBM.FreeBlocks]);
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

procedure TfmVol.FormCreate(Sender: TObject);
var
  Mi: TMenuItem;
begin
  FPopup := TPopupMenu.Create(Self);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '&Open';
  Mi.OnClick := @lvDirDblClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '&View...';
  Mi.OnClick := @miViewClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '-';
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '&Export selected...';
  Mi.OnClick := @btnExportClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := 'Export &all...';
  Mi.OnClick := @miExportAllClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '-';
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '&Import files...';
  Mi.OnClick := @btnImportClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := 'Import &directory...';
  Mi.OnClick := @btnImportDirClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '-';
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := 'New &folder...';
  Mi.OnClick := @btnNewFolderClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '&Rename...';
  Mi.OnClick := @btnRenameClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '&Delete';
  Mi.OnClick := @btnDeleteClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '-';
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := 'Refres&h';
  Mi.OnClick := @btnRefreshClick;
  FPopup.Items.Add(Mi);

  Mi := TMenuItem.Create(FPopup);
  Mi.Caption := '&Info...';
  Mi.OnClick := @btnInfoClick;
  FPopup.Items.Add(Mi);

  lvDir.PopupMenu := FPopup;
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
begin
  if FVolume = nil then begin
    exit;
  end;
  Nm := 'NEWDIR';
  if not InputQuery('New folder', 'ProDOS name:', Nm) then begin
    exit;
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
  Dlg: TOpenDialog;
  Dir: TProDosDirectory;
  i: integer;
begin
  if FVolume = nil then begin
    exit;
  end;
  Dlg := TOpenDialog.Create(nil);
  try
    Dlg.Title := 'Import files';
    Dlg.Options := [ofFileMustExist, ofAllowMultiSelect, ofEnableSizing];
    if not Dlg.Execute then begin
      exit;
    end;
    try
      Dir := TProDosDirectory.Create(FVolume, FDirBlk);
      try
        for i := 0 to Dlg.Files.Count - 1 do begin
          Dir.ImportFile(Dlg.Files[i]);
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
  finally
    Dlg.Free;
  end;
end;

procedure TfmVol.btnImportDirClick(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
  Dir: TProDosDirectory;
begin
  if FVolume = nil then begin
    exit;
  end;
  Dlg := TSelectDirectoryDialog.Create(nil);
  try
    Dlg.Title := 'Import directory';
    if not Dlg.Execute then begin
      exit;
    end;
    try
      Dir := TProDosDirectory.Create(FVolume, FDirBlk);
      try
        Dir.ImportFiles(Dlg.FileName);
      finally
        Dir.Free;
      end;
      Reload;
    except
      on E: Exception do begin
        MessageDlg('Import directory', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TfmVol.btnExportClick(Sender: TObject);
var
  Nm: string;
  Dir: TProDosDirectory;
  Itm: TProDosItem;
  Kind: byte;
  SaveDlg: TSaveDialog;
  DirDlg: TSelectDirectoryDialog;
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
        DirDlg := TSelectDirectoryDialog.Create(nil);
        try
          DirDlg.Title := 'Export directory to';
          if DirDlg.Execute then begin
            SelDir := TProDosDirectory.Create(FVolume, PProDosFileItem(@Itm)^.PosBlk);
            try
              SelDir.ExportDir(DirDlg.FileName);
            finally
              SelDir.Free;
            end;
          end;
        finally
          DirDlg.Free;
        end;
        exit;
      end;
      SaveDlg := TSaveDialog.Create(nil);
      try
        SaveDlg.Title := 'Export file';
        SaveDlg.FileName := LocalName(PProDosFileItem(@Itm));
        SaveDlg.Options := SaveDlg.Options + [ofOverwritePrompt];
        if SaveDlg.Execute then begin
          Dir.ExportFile(Itm, SaveDlg.FileName);
        end;
      finally
        SaveDlg.Free;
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
  DirDlg: TSelectDirectoryDialog;
begin
  if FVolume = nil then begin
    exit;
  end;
  DirDlg := TSelectDirectoryDialog.Create(nil);
  try
    DirDlg.Title := 'Export directory to';
    if not DirDlg.Execute then begin
      exit;
    end;
    try
      Dir := TProDosDirectory.Create(FVolume, FDirBlk);
      try
        Dir.ExportDir(DirDlg.FileName);
      finally
        Dir.Free;
      end;
      MessageDlg('Export completed',
        'Files exported to' + LineEnding + DirDlg.FileName,
        mtInformation, [mbOK], 0);
    except
      on E: Exception do begin
        MessageDlg('Export', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    DirDlg.Free;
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
  NewNm := OldNm;
  if not InputQuery('Rename', 'New ProDOS name:', NewNm) then begin
    exit;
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
  MessageDlg('Volume information', S, mtInformation, [mbOK], 0);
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
        S := Format('Name: %s' + LineEnding + 'Type: %s' + LineEnding +
          'Size: %d bytes' + LineEnding + 'Blocks: %d' + LineEnding + 'Created: %s' +
          LineEnding + 'Modified: %s' + LineEnding + 'Access: $%.2x' + LineEnding + 'Auxiliary: $%.4x',
          [ProDos.GetName(@Itm), Knd2Ext(PProDosFileItem(@Itm)^.Kind), ProDosFileSizeOf(@Itm),
          SizBlk, FormatProdosDate(CreaDate), FormatProdosDate(ModiDate), Access, AuxBit]);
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
    MessageDlg('Entry information', S, mtInformation, [mbOK], 0);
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
  Dlg: TForm;
  Memo: TMemo;
  Btn: TButton;
begin
  Nm := SelectedName;
  if Nm = '' then begin
    ShowVolumeInfo;
    exit;
  end;
  if FVolume = nil then begin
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

  Dlg := TForm.CreateNew(nil);
  try
    Dlg.Caption := Nm + ' - ' + FVolume.Header.Name;
    Dlg.Width := 720;
    Dlg.Height := 520;
    Dlg.Position := poMainFormCenter;
    Memo := TMemo.Create(Dlg);
    Memo.Parent := Dlg;
    Memo.Align := alClient;
    Memo.ScrollBars := ssBoth;
    Memo.WordWrap := False;
    Memo.ReadOnly := True;
    Memo.Font.Name := 'Monospace';
    Memo.Lines.Text := ViewText;
    Btn := TButton.Create(Dlg);
    Btn.Parent := Dlg;
    Btn.Caption := 'Close';
    Btn.ModalResult := mrOk;
    Btn.Align := alBottom;
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

procedure TfmVol.miViewClick(Sender: TObject);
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
