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
unit ProDosFS;

{$MODE Delphi}

interface

uses
  FileSys, ProDos, SysUtils, Classes;

type

  EFSVBMError = class(EFSError);
  EFSNoFreeBlk = class(EFSVBMError);
  EFSBadBlkMrk = class(EFSVBMError);

type

  TProDosVolume = class;
  TProDosVolumeInfo = class;
  TProDosDirectory = class;

  TVBM = class
  private
    Volume: TProDosVolume;
    VBMBlk: integer;
    Size: integer;
    FTotalBlocks: integer;
    FreeBlk: integer;
    FirstFreeBlk: integer;
    Map: array[0..8191] of uint8;
    Changed: boolean;
  public
    property BitmapBlock: integer read VBMBlk;
    property TotalBlocks: integer read FTotalBlocks;
    property FreeBlocks: integer read FreeBlk;
  protected
    function SeekBitBlock(Blk: uint16; var Pos: uint16; var Msk: uint8): boolean;
  public
    (* Volume BitMap functions *)
    constructor Create(aVolume: TProDosVolume; loadIt: boolean);
    procedure Init;
    procedure Load;
    procedure Save;
    function IsFreeBlock(Blk: uint16): boolean;
    procedure MarkBlock(Blk: uint16; Free: boolean);
    function GetFreeBlock: uint16;
  end;

  TProDosVolumeInfo = class(TFSEntry)
  private
    FVolInfo: TProDosVolItem;
  public
    property Info: TProDosVolItem read FVolInfo;
  protected
    function GetName: string; override;
  public
    constructor Create(aVolume: TProDosVolume; loadIt: boolean);
    procedure Rename(const NewName: string); override;
    procedure Delete; override;
    procedure Load;
    procedure Save;
  end;

  TProDosVolume = class(TFSVolume)
  private
    FFile: file;
    FRootDirBlock: integer;
    FRootDirSize: integer;
    FVBM: TVBM;
    FInfo: TProDosVolumeInfo;
  protected
    procedure SetRootDirBlock(aBlock: integer);
    procedure SetRootDirSize(aSize: integer);
  public
    property RootDirBlock: integer read FRootDirBlock write SetRootDirBlock;
    property RootDirSize: integer read FRootDirSize write SetRootDirSize;
    property VBM: TVBM read FVBM;
    property Header: TProDosVolumeInfo read FInfo;
  public
    (* disk functions *)
    constructor Create;
    procedure Init(NumBlk: integer);
    procedure ReadBlock(BlkNum: uint16; var Block: TBlock);
    procedure WriteBlock(BlkNum: uint16; var Block: TBlock);
    procedure Open; override;
    function GetRoot: TFSDirectory; override;
    function GetProDosRoot: TProDosDirectory;
    procedure Close; override;
  end;

  TProDosSearchRec = class
  public
    Blk: uint16;
    Pos: uint16;
    Rest: integer;
    Buf: TBlock;
  end;

  TProDosDirectory = class(TFSDirectory)
  protected
    FDirInfo: TProDosDirItem;
    FDirBlk: integer;
  public
    property Info: TProDosDirItem read FDirInfo;
    property DirBlk: integer read FDirBlk;
  protected
    function GetName: string; override;
    function ParentKeyBlock: integer;
    procedure ChangeNumItem(Delta: integer);
    function FindFreeSlot(var Blk: uint16; var Pos: uint16): boolean;
    procedure InsertEntry(Blk: uint16; Pos: uint16; const Item: TProDosFileItem);
    procedure FreeFileBlocks(const Item: TProDosFileItem);
  public
    (* dir functions *)
    constructor Create(AVolume: TProDosVolume; ABlock: uint16);
    procedure Rename(const NewName: string); override;
    procedure Delete; override;
    function FindFirst(var SearchRec: TObject): TFSEntry; override;
    function FindNext(var SearchRec: TObject): TFSEntry; override;
    procedure FindClose(var SearchRec: TObject); override;
    procedure CdUp; override;
    procedure MkDir(const DirName: string); override;
    procedure CdDir(const DirName: string); override;
    function NewFile(const FileName: string): TFSFile; override;
  public
    function FindItemEx(const Name: string; var Item: TProDosItem; var Blk: uint16; var Pos: uint16): boolean;
    function FindItemByName(Name: string; var Item: TProDosItem): boolean;
    procedure ExportFile(var Item: TProDosItem; const OutName: string);
    procedure ExportDir(const OutDir: string);
    procedure ImportFile(const InName: string);
    procedure ImportFiles(const InPath: string);
    procedure RenameItem(const OldName, NewName: string);
    procedure DeleteItem(const Name: string);
    procedure ReplaceFileContent(const AName: string; Data: TMemoryStream; var Item: TProDosFileItem);
  end;

  TProDosFile = class(TFSFile)
  protected
    FFileInfo: TProDosFileItem;
    FData: TMemoryStream;
    FModified: boolean;
    procedure LoadContents;
    procedure StoreContents;
  public
    property Info: TProDosFileItem read FFileInfo;
  protected
    function GetFileSize: longint; override;
    function GetName: string; override;
  public
    constructor Create(ADirectory: TFSDirectory; const AInfo: TProDosFileItem); overload;
    destructor Destroy; override;
    procedure Open; override;
    procedure Rename(const NewName: string); override;
    procedure Delete; override;
    procedure Read(var Buf; Size: integer); override;
    procedure Write(var Buf; Size: integer); override;
    procedure Truncate; override;
    procedure Close; override;
  end;

implementation

const
  BitMask: array[0..7] of uint8 = (128, 64, 32, 16, 8, 4, 2, 1);

constructor TVBM.Create(aVolume: TProDosVolume; loadIt: boolean);
begin
  Volume := aVolume;
  VBMBlk := Volume.Header.Info.VBMBlk;
  FTotalBlocks := Volume.Header.Info.TotalBlk + 1;
  Size := (TotalBlocks + (BlockSize * 8) - 1) div (BlockSize * 8);
  if (loadIt) then begin
    Load;
  end;
end;

procedure TVBM.Init;
var
  i: integer;
begin
  FillChar(Map, SizeOf(Map), 0);
  FirstFreeBlk := VBMBlk + Size;
  FreeBlk := FTotalBlocks - FirstFreeBlk;
  for i := FirstFreeBlk to FTotalBlocks - 1 do begin
    Map[i shr 3] := Map[i shr 3] or BitMask[i and $07];
  end;
  Changed := True;
end;

procedure TVBM.Load;
var
  Block: TBlock;
  i: integer;
  Blk: longint;
  Pos: integer;
begin
  FillChar(Map, SizeOf(Map), 0);
  FreeBlk := 0;
  FirstFreeBlk := 0;
  Changed := False;
  for i := VBMBlk to VBMBlk + Size - 1 do begin
    Volume.ReadBlock(i, Block);
    Move(Block, Map[(i - VBMBlk) * BlockSize], BlockSize);
  end;
  Blk := 0;
  Pos := 0;
  for i := 0 to FTotalBlocks - 1 do begin
    if (Map[Blk] and BitMask[Pos]) <> 0 then begin
      Inc(FreeBlk);
      if (FirstFreeBlk = 0) then begin
        FirstFreeBlk := i;
      end;
    end;
    Inc(Pos);
    if (Pos = 8) then begin
      Inc(Blk);
      Pos := 0;
    end;
  end;
end;

procedure TVBM.Save;
var
  i: integer;
  Block: TBlock;
begin
  if Changed then begin
    for i := VBMBlk to VBMBlk + Size - 1 do begin
      Move(Map[(i - VBMBlk) * BlockSize], Block, BlockSize);
      Volume.WriteBlock(i, Block);
    end;
    Changed := False;
  end;
end;

procedure TVBM.MarkBlock(Blk: uint16; Free: boolean);
var
  Pos: uint16;
  Msk: uint8;
  isFree: boolean;
begin
  Pos := Blk shr 3;
  Msk := BitMask[Blk and $07];
  isFree := (Map[Pos] and Msk) <> 0;
  if Free then begin
    if not isFree then begin
      Changed := True;
      Map[Pos] := Map[Pos] or Msk;
      if Blk < FirstFreeBlk then begin
        FirstFreeBlk := Blk;
      end;
      Inc(FreeBlk);
    end
    else begin
      raise EFSBadBlkMrk.Create('');
    end;
  end
  else begin
    if isFree then begin
      Changed := True;
      Map[Pos] := Map[Pos] and (not Msk);
      Dec(FreeBlk);
    end
    else begin
      raise EFSBadBlkMrk.Create('');
    end;
  end;
end;

function TVBM.IsFreeBlock(Blk: uint16): boolean;
var
  Pos: uint16;
  Msk: uint8;
begin
  Pos := Blk shr 3;
  Msk := BitMask[Blk and $07];
  Result := (Map[Pos] and Msk) <> 0;
end;

function TVBM.SeekBitBlock(Blk: uint16; var Pos: uint16; var Msk: uint8): boolean;
begin
  Pos := Blk shr 3;
  Msk := BitMask[Blk and $07];
  Result := (Map[Pos] and Msk) <> 0;
end;

function TVBM.GetFreeBlock: uint16;
var
  i: uint16;
begin
  if FTotalBlocks = 0 then begin
    raise EFSNoFreeBlk.Create('');
  end;
  for i := FirstFreeBlk to FTotalBlocks - 1 do begin
    if IsFreeBlock(i) then begin
      FirstFreeBlk := i;
      GetFreeBlock := i;
      exit;
    end;
  end;
  raise EFSNoFreeBlk.Create('');
end;

constructor TProDosVolume.Create;
begin
  FRootDirBlock := ProDos.RootDirBlock;
  FVBM := nil;
  FInfo := nil;
end;

procedure TProDosVolume.Init(NumBlk: integer);
var
  Buf: TBlock;
  Dir: TDirBlock absolute Buf;
  size, i, VBMSize: integer;
  Nam: string;
begin
  CheckActive(False);
  if FilePath = '' then begin
    raise EFSVolError.Create('Volume file name not set');
  end;
  if (NumBlk < 0) or (NumBlk > $FFFF) then begin
    raise EFSVolError.Create('Invalid number of blocks');
  end;
  size := (NumBlk + 1);
  VBMSize := (size + (BlockSize * 8) - 1) div (BlockSize * 8);
  if (FVBM <> nil) or (FInfo <> nil) then begin
    if FVBM <> nil then begin
      FVBM.Free;
      FVBM := nil;
    end;
    if FInfo <> nil then begin
      FInfo.Free;
      FInfo := nil;
    end;
    CloseFile(FFile);
  end;
  FRootDirBlock := ProDos.RootDirBlock;
  Assign(FFile, FilePath);
  Rewrite(FFile, 1);
  (* zero the whole volume *)
  FillChar(Buf, SizeOf(Buf), 0);
  for i := 0 to NumBlk do begin
    WriteBlock(i, Buf);
  end;
  (* build the volume directory header *)
  FInfo := TProDosVolumeInfo.Create(Self, False);
  Nam := 'NEWDISK';
  with FInfo.FVolInfo do begin
    KndLen := $F0 or Length(Nam);
    Move(Nam[1], VolName, Length(Nam));
    CreaDate := ConvertDate(Now);
    VerPro := 0;
    MinPro := 0;
    Access := af_Delete + af_Rename + af_Write + af_Read;
    ItmLen := SizeOf(TProDosVolItem);
    ItmInBlk := 13;
    NumItem := 0;
    VBMBlk := VBMBlock;
    TotalBlk := NumBlk;
  end;
  (* write the directory: key block plus the reserved blocks before the VBM *)
  for i := RootDirBlock to VBMBlock - 1 do begin
    FillChar(Buf, SizeOf(Buf), 0);
    if i > RootDirBlock then begin
      Dir.prvBlk := i - 1;
    end
    else begin
      Dir.prvBlk := 0;
    end;
    if i < VBMBlock - 1 then begin
      Dir.nxtBlk := i + 1;
    end
    else begin
      Dir.nxtBlk := 0;
    end;
    if i = RootDirBlock then begin
      Dir.items[1].asVolume := FInfo.FVolInfo;
    end;
    WriteBlock(i, Buf);
  end;
  (* initialize and save the volume bitmap *)
  FVBM := TVBM.Create(Self, False);
  FVBM.Init;
  FVBM.Save;
end;

procedure TProDosVolume.SetRootDirBlock(ABlock: integer);
begin
  CheckActive(False);
  FRootDirBlock := ABlock;
end;

procedure TProDosVolume.SetRootDirSize(ASize: integer);
begin
  CheckActive(False);
  FRootDirSize := ASize;
end;

procedure TProDosVolume.Open;
begin
  CheckActive(False);
  Assign(FFile, FilePath);
  if FileExists(FilePath) then begin
    Reset(FFile, 1);
  end
  else begin
    raise EFSIOError.Create('File path is invalid');
  end;
  FInfo := TProDosVolumeInfo.Create(Self, True);
  FVBM := TVBM.Create(Self, True);
end;

function TProDosVolume.GetRoot: TFSDirectory;
begin
  Result := TProDosDirectory.Create(Self, RootDirBlock);
end;

function TProDosVolume.GetProDosRoot: TProDosDirectory;
begin
  Result := TProDosDirectory.Create(Self, RootDirBlock);
end;

procedure TProDosVolume.ReadBlock(BlkNum: uint16; var Block: TBlock);
var
  rd: integer;
begin
  Seek(FFile, longint(BlkNum) * BlockSize);
  BlockRead(FFile, Block, BlockSize, rd);
  if rd <> BlockSize then begin
    raise EFSIOReadError.Create('');
  end;
end;

procedure TProDosVolume.WriteBlock(BlkNum: uint16; var Block: TBlock);
var
  wr: integer;
begin
  Seek(FFile, longint(BlkNum) * BlockSize);
  BlockWrite(FFile, Block, BlockSize, wr);
  if wr <> BlockSize then begin
    raise EFSIOWriteError.Create('');
  end;
end;

procedure TProDosVolume.Close;
begin
  if FVBM <> nil then begin
    FVBM.Save;
    FVBM.Free;
    FVBM := nil;
  end;
  if FInfo <> nil then begin
    FInfo.Free;
    FInfo := nil;
  end;
  CloseFile(FFile);
end;

constructor TProDosVolumeInfo.Create(aVolume: TProDosVolume; loadIt: boolean);
begin
  FVolume := aVolume;
  FillChar(FVolInfo, SizeOf(FVolInfo), 0);
  if loadIt then begin
    Load;
  end;
end;

function TProDosVolumeInfo.GetName: string;
begin
  Result := ProDos.GetName(@FVolInfo);
end;

procedure TProDosVolumeInfo.Rename(const NewName: string);
begin
  ProDos.SetName(@FVolInfo, NewName);
  Save;
end;

procedure TProDosVolumeInfo.Delete;
begin
  raise EFSVolError.Create('Impossible to delete Volume information');
end;

procedure TProDosVolumeInfo.Load;
var
  Block: TBlock;
begin
  with TProDosVolume(Volume) do begin
    ReadBlock(RootDirBlock, Block);
    Move(Block.raw[4], FVolInfo, Sizeof(FVolInfo));
  end;
end;

procedure TProDosVolumeInfo.Save;
var
  Block: TBlock;
begin
  with TProDosVolume(Volume) do begin
    ReadBlock(RootDirBlock, Block);
    Move(FVolInfo, Block.raw[4], Sizeof(FVolInfo));
    WriteBlock(RootDirBlock, Block);
  end;
end;

constructor TProDosDirectory.Create(AVolume: TProDosVolume; ABlock: uint16);
var
  Buf: TBlock;
begin
  inherited Create(AVolume);
  FDirBlk := ABlock;
  AVolume.ReadBlock(DirBlk, Buf);
  Move(Buf.raw[4], FDirInfo, SizeOf(FDirInfo));
end;

function TProDosDirectory.GetName: string;
begin
  Result := ProDos.GetName(@FDirInfo);
end;

procedure TProDosDirectory.Rename(const NewName: string);
var
  PBlk: uint16;
  Parent: TProDosDirectory;
  Buf: TBlock;
begin
  if (Info.KndLen and $F0) <> $E0 then begin
    raise EFSDirError.Create('Not a subdirectory');
  end;
  PBlk := ParentKeyBlock;
  if PBlk = 0 then begin
    raise EFSDirError.Create('Parent directory not found');
  end;
  Parent := TProDosDirectory.Create(TProDosVolume(Volume), PBlk);
  try
    Parent.RenameItem(Name, NewName);
  finally
    Parent.Free;
  end;
  TProDosVolume(Volume).ReadBlock(DirBlk, Buf);
  Move(Buf.raw[4], FDirInfo, SizeOf(FDirInfo));
end;

procedure TProDosDirectory.Delete;
var
  PBlk: uint16;
  Parent: TProDosDirectory;
begin
  if (Info.KndLen and $F0) <> $E0 then begin
    raise EFSDirError.Create('Not a subdirectory');
  end;
  if Info.NumItem <> 0 then begin
    raise EFSDirError.Create('Directory not empty');
  end;
  PBlk := ParentKeyBlock;
  if PBlk = 0 then begin
    raise EFSDirError.Create('Parent directory not found');
  end;
  Parent := TProDosDirectory.Create(TProDosVolume(Volume), PBlk);
  try
    Parent.DeleteItem(Name);
  finally
    Parent.Free;
  end;
end;

function TProDosDirectory.FindFirst(var SearchRec: TObject): TFSEntry;
var
  R: TProDosSearchRec;
begin
  FindClose(SearchRec);
  R := TProDosSearchRec.Create;
  R.Blk := DirBlk;
  R.Pos := 4;
  R.Rest := Info.NumItem;
  TProDosVolume(Volume).ReadBlock(R.Blk, R.Buf);
  SearchRec := R;
  Result := FindNext(SearchRec);
end;

function TProDosDirectory.FindNext(var SearchRec: TObject): TFSEntry;
var
  R: TProDosSearchRec;
  Itm: PProDosItem;
  Kind: byte;
  Nxt: uint16;
begin
  Result := nil;
  if SearchRec = nil then begin
    exit;
  end;
  R := TProDosSearchRec(SearchRec);
  while R.Rest > 0 do begin
    if R.Pos + Info.ItmLen > BlockSize then begin
      Nxt := PProDosChain(@R.Buf)^.NxtBlk;
      if Nxt = 0 then begin
        exit;
      end;
      R.Blk := Nxt;
      R.Pos := 4;
      TProDosVolume(Volume).ReadBlock(R.Blk, R.Buf);
    end;
    Itm := PProDosItem(@R.Buf.raw[R.Pos]);
    Kind := (Itm^.KndLen and $F0) shr 4;
    if (Kind <> 0) and (Kind <> $E) and (Kind <> $F) then begin
      Dec(R.Rest);
      if (Kind >= 1) and (Kind <= 3) then begin
        Result := TProDosFile.Create(Self, PProDosFileItem(Itm)^);
        Inc(R.Pos, Info.ItmLen);
        exit;
      end
      else if Kind = $D then begin
        Result := TProDosDirectory.Create(TProDosVolume(Volume), PProDosFileItem(Itm)^.PosBlk);
        Inc(R.Pos, Info.ItmLen);
        exit;
      end;
    end;
    Inc(R.Pos, Info.ItmLen);
  end;
end;

procedure TProDosDirectory.FindClose(var SearchRec: TObject);
begin
  if SearchRec <> nil then begin
    SearchRec.Free;
    SearchRec := nil;
  end;
end;

function TProDosDirectory.ParentKeyBlock: integer;
var
  Buf: TBlock;
  Blk: uint16;
begin
  Result := 0;
  if (Info.KndLen and $F0) <> $E0 then begin
    exit;
  end;
  Blk := Info.PrntBlk;
  while Blk <> 0 do begin
    Result := Blk;
    TProDosVolume(Volume).ReadBlock(Blk, Buf);
    Blk := Buf.asDir.PrvBlk;
  end;
end;

procedure TProDosDirectory.ChangeNumItem(Delta: integer);
var
  Buf: TBlock;
  Hdr: PProDosDirItem;
begin
  with TProDosVolume(Volume) do begin
    ReadBlock(DirBlk, Buf);
    Hdr := PProDosDirItem(@Buf.raw[4]);
    if Delta < 0 then begin
      Dec(Hdr^.NumItem, -Delta);
    end
    else begin
      Inc(Hdr^.NumItem, Delta);
    end;
    WriteBlock(DirBlk, Buf);
  end;
  if Delta < 0 then begin
    Dec(FDirInfo.NumItem, -Delta);
  end
  else begin
    Inc(FDirInfo.NumItem, Delta);
  end;
end;

function TProDosDirectory.FindFreeSlot(var Blk: uint16; var Pos: uint16): boolean;
var
  Buf, NewBuf: TBlock;
  Lnk: array[0..1] of uint16 absolute Buf;
  Nxt: uint16;
  Vol: TProDosVolume;
begin
  Result := False;
  if Info.ItmLen = 0 then begin
    exit;
  end;
  Vol := TProDosVolume(Volume);
  Blk := DirBlk;
  Pos := 4 + Info.ItmLen;
  Vol.ReadBlock(Blk, Buf);
  repeat
    if Pos + Info.ItmLen > BlockSize then begin
      Nxt := Lnk[1];
      if Nxt = 0 then begin
        Nxt := Vol.VBM.GetFreeBlock;
        Vol.VBM.MarkBlock(Nxt, False);
        Lnk[1] := Nxt;
        Vol.WriteBlock(Blk, Buf);
        FillChar(NewBuf, SizeOf(NewBuf), 0);
        PProDosChain(@NewBuf)^.PrvBlk := Blk;
        Buf := NewBuf;
        Blk := Nxt;
        Pos := 4;
      end
      else begin
        Blk := Nxt;
        Pos := 4;
        Vol.ReadBlock(Blk, Buf);
      end;
    end;
    if (PProDosItem(@Buf.raw[Pos])^.KndLen and $F0) = 0 then begin
      Result := True;
      exit;
    end;
    Inc(Pos, Info.ItmLen);
  until False;
end;

procedure TProDosDirectory.InsertEntry(Blk: uint16; Pos: uint16; const Item: TProDosFileItem);
var
  Buf: TBlock;
  It: TProDosFileItem;
begin
  It := Item;
  It.NumBlk := DirBlk;
  TProDosVolume(Volume).ReadBlock(Blk, Buf);
  PProDosFileItem(@Buf.raw[Pos])^ := It;
  TProDosVolume(Volume).WriteBlock(Blk, Buf);
  ChangeNumItem(1);
end;

procedure TProDosDirectory.FreeFileBlocks(const Item: TProDosFileItem);
var
  Vol: TProDosVolume;
  Buf, Ent: TBlock;
  Knd, i, j: integer;
  DataCount, IndexCount: integer;
  Ptr, IndexBlk: uint16;

  procedure FreeBlock(Blk: uint16);
  begin
    if (Blk <> 0) and (not Vol.VBM.IsFreeBlock(Blk)) then begin
      Vol.VBM.MarkBlock(Blk, True);
    end;
  end;

begin
  Vol := TProDosVolume(Volume);
  Knd := (Item.KndLen and $F0) shr 4;
  case Knd of
    1: begin
      FreeBlock(Item.PosBlk);
    end;
    2: begin
      if Item.PosBlk <> 0 then begin
        Vol.ReadBlock(Item.PosBlk, Buf);
        for i := 0 to integer(Item.SizBlk) - 2 do begin
          Ptr := Buf.raw[i] + 256 * Buf.raw[i + (BlockSize div 2)];
          FreeBlock(Ptr);
        end;
        FreeBlock(Item.PosBlk);
      end;
    end;
    3: begin
      if Item.PosBlk <> 0 then begin
        DataCount := (ProDosFileSizeOf(PProDosFileItem(@Item)) + BlockSize - 1) div BlockSize;
        IndexCount := (DataCount + 255) div 256;
        Vol.ReadBlock(Item.PosBlk, Buf);
        for j := 0 to IndexCount - 1 do begin
          IndexBlk := Buf.raw[j] + 256 * Buf.raw[j + (BlockSize div 2)];
          if IndexBlk <> 0 then begin
            Vol.ReadBlock(IndexBlk, Ent);
            for i := 0 to 255 do begin
              Ptr := Ent.raw[i] + 256 * Ent.raw[i + (BlockSize div 2)];
              FreeBlock(Ptr);
            end;
            FreeBlock(IndexBlk);
          end;
        end;
        FreeBlock(Item.PosBlk);
      end;
    end;
  end;
end;

procedure TProDosDirectory.MkDir(const DirName: string);
var
  Nm: string;
  Tmp: TProDosItem;
  Item: TProDosFileItem;
  Buf: TBlock;
  SubBlk, EBlk, EPos: uint16;
  Slot: integer;
  Vol: TProDosVolume;
begin
  Nm := UpperCase(Trim(DirName));
  if not ValidName(Nm) then begin
    raise EFSDirError.Create('Invalid ProDOS name: ' + DirName);
  end;
  if FindItemByName(Nm, Tmp) then begin
    raise EFSDirError.Create('Name already exists: ' + Nm);
  end;
  Vol := TProDosVolume(Volume);
  if not FindFreeSlot(EBlk, EPos) then begin
    raise EFSDirError.Create('Directory is full');
  end;
  Slot := (EPos - 4) div Info.ItmLen + 1;
  SubBlk := Vol.VBM.GetFreeBlock;
  Vol.VBM.MarkBlock(SubBlk, False);
  FillChar(Buf, SizeOf(Buf), 0);
  with PProDosDirItem(@Buf.raw[4])^ do begin
    KndLen := $E0 or Length(Nm);
    Move(Nm[1], SubName, Length(Nm));
    CreaDate := ConvertDate(Now);
    VerPro := 0;
    MinPro := 0;
    Access := af_Delete + af_Rename + af_Write + af_Read;
    ItmLen := Info.ItmLen;
    ItmInBlk := 13;
    NumItem := 0;
    PrntBlk := EBlk;
    PrntPos := Slot;
    PrntItSz := Info.ItmLen;
  end;
  Vol.WriteBlock(SubBlk, Buf);
  FillChar(Item, SizeOf(Item), 0);
  Item.KndLen := $D0 or Length(Nm);
  Move(Nm[1], Item.FileName, Length(Nm));
  Item.Kind := $0F;
  Item.PosBlk := SubBlk;
  Item.SizBlk := 1;
  Item.Size[0] := 0;
  Item.Size[1] := 2;
  Item.Size[2] := 0;
  Item.CreaDate := ConvertDate(Now);
  Item.ModiDate := Item.CreaDate;
  Item.VerPro := 0;
  Item.MinPro := 0;
  Item.Access := af_Delete + af_Rename + af_Write + af_Read;
  Item.AuxBit := 0;
  InsertEntry(EBlk, EPos, Item);
  Vol.VBM.Save;
end;

procedure TProDosDirectory.CdDir(const DirName: string);
var
  Item: TProDosItem;
  Blk: uint16;
  Buf: TBlock;
begin
  if not FindItemByName(DirName, Item) then begin
    raise EFSDirError.Create('Directory not found: ' + DirName);
  end;
  if (Item.KndLen and $F0) <> $D0 then begin
    raise EFSDirError.Create('Not a directory: ' + DirName);
  end;
  Blk := PProDosFileItem(@Item)^.PosBlk;
  TProDosVolume(Volume).ReadBlock(Blk, Buf);
  FDirBlk := Blk;
  Move(Buf.raw[4], FDirInfo, SizeOf(FDirInfo));
end;

function TProDosDirectory.NewFile(const FileName: string): TFSFile;
var
  Nm: string;
  Tmp: TProDosItem;
  Item: TProDosFileItem;
  Buf: TBlock;
  DataBlk, EBlk, EPos: uint16;
  Vol: TProDosVolume;
begin
  Nm := UpperCase(Trim(FileName));
  if not ValidName(Nm) then begin
    raise EFSDirError.Create('Invalid ProDOS name: ' + FileName);
  end;
  if FindItemByName(Nm, Tmp) then begin
    raise EFSDirError.Create('Name already exists: ' + Nm);
  end;
  Vol := TProDosVolume(Volume);
  if not FindFreeSlot(EBlk, EPos) then begin
    raise EFSDirError.Create('Directory is full');
  end;
  DataBlk := Vol.VBM.GetFreeBlock;
  Vol.VBM.MarkBlock(DataBlk, False);
  FillChar(Buf, SizeOf(Buf), 0);
  Vol.WriteBlock(DataBlk, Buf);
  FillChar(Item, SizeOf(Item), 0);
  ProDos.SetName(PProDosItem(@Item), Nm);
  Item.KndLen := $10 or (Item.KndLen and $0F);
  Item.Kind := Ext2Knd(ExtractFileExt(Nm));
  Item.PosBlk := DataBlk;
  Item.SizBlk := 1;
  Item.Size[0] := 0;
  Item.Size[1] := 0;
  Item.Size[2] := 0;
  Item.CreaDate := ConvertDate(Now);
  Item.ModiDate := Item.CreaDate;
  Item.VerPro := 0;
  Item.MinPro := 0;
  Item.Access := af_Delete + af_Rename + af_Write + af_Read;
  Item.AuxBit := 0;
  InsertEntry(EBlk, EPos, Item);
  Vol.VBM.Save;
  Result := TProDosFile.Create(Self, Item);
end;

procedure TProDosDirectory.CdUp;
var
  Buf: TBlock;
  Blk, KeyBlk: uint16;
begin
  if ((Info.KndLen and $F0) <> $E0) then begin
    exit;
  end;
  Blk := Info.PrntBlk;
  KeyBlk := 0;
  while Blk <> 0 do begin
    KeyBlk := Blk;
    TProDosVolume(Volume).ReadBlock(Blk, Buf);
    Blk := PProDosChain(@Buf)^.PrvBlk;
  end;
  if KeyBlk = 0 then begin
    exit;
  end;
  FDirBlk := KeyBlk;
  TProDosVolume(Volume).ReadBlock(FDirBlk, Buf);
  Move(Buf.raw[4], FDirInfo, SizeOf(FDirInfo));
end;

function TProDosDirectory.FindItemByName(Name: string; var Item: TProDosItem): boolean;
var
  Buf: TBlock;
  Lnk: PProDosChain;
  Itm: PProDosItem;
  Pos: uint16;
  i: uint16;
  Nm: string;
  Kind: byte;
begin
  Name := LowerCase(Name);
  with TProDosVolume(Volume) do begin
    Result := False;
    i := 0;
    Lnk := PProDosChain(@Buf);
    Pos := 4;
    ReadBlock(DirBlk, Buf);
    while i < Info.NumItem do begin
      if Pos + Info.ItmLen > BlockSize then begin
        if Lnk^.NxtBlk = 0 then begin
          break;
        end;
        Pos := 4;
        ReadBlock(Lnk^.NxtBlk, Buf);
      end;
      Itm := @Buf.raw[Pos];
      Kind := (Itm^.KndLen and $F0) shr 4;
      if (Kind <> 0) and (Kind <> $E) and (Kind <> $F) then begin
        Inc(i);
        Nm := LowerCase(Prodos.GetName(Itm));
        if Name = Nm then begin
          Item := Itm^;
          Result := True;
          break;
        end;
      end;
      Inc(Pos, Info.ItmLen);
    end;
  end;
end;

function TProDosDirectory.FindItemEx(const Name: string; var Item: TProDosItem; var Blk: uint16; var Pos: uint16): boolean;
var
  Buf: TBlock;
  Lnk: PProDosChain;
  Itm: PProDosItem;
  CurPos: uint16;
  i: uint16;
  Nm: string;
  Kind: byte;
begin
  Nm := LowerCase(Name);
  Result := False;
  Blk := 0;
  Pos := 0;
  with TProDosVolume(Volume) do begin
    i := 0;
    Lnk := PProDosChain(@Buf);
    CurPos := 4;
    Blk := DirBlk;
    ReadBlock(Blk, Buf);
    while i < Info.NumItem do begin
      if CurPos + Info.ItmLen > BlockSize then begin
        if Lnk^.NxtBlk = 0 then begin
          break;
        end;
        CurPos := 4;
        Blk := Lnk^.NxtBlk;
        ReadBlock(Blk, Buf);
      end;
      Itm := PProDosItem(@Buf.raw[CurPos]);
      Kind := (Itm^.KndLen and $F0) shr 4;
      if (Kind <> 0) and (Kind <> $E) and (Kind <> $F) then begin
        Inc(i);
        if Nm = LowerCase(ProDos.GetName(Itm)) then begin
          Item := Itm^;
          Pos := CurPos;
          Result := True;
          break;
        end;
      end;
      Inc(CurPos, Info.ItmLen);
    end;
  end;
end;

procedure TProDosDirectory.ExportFile(var Item: TProDosItem; const OutName: string);
var
  Siz: longint;
  i, j, Ps, Bs: integer;
  Err: integer;
  Dat, Ent, Ent1: TBlock;
  Out: file;
  FilKnd: integer;
begin
  FilKnd := (Item.KndLen and $F0) shr 4;
  if (FilKnd < 1) or (FilKnd > 3) then begin
    raise EFSFileError.Create('Invalid file kind');
  end;
  if OutName = '' then begin
    raise EFSFileError.Create('Empty output file name');
  end;
  if ExtractFileDir(OutName) <> '' then begin
    ForceDirectories(ExtractFileDir(OutName));
  end;
  Assign(Out, OutName);
  Rewrite(Out, 1);
  with TProDosVolume(Volume), PProDosFileItem(@Item)^ do begin
    Siz := (longint(Size[2]) * 256 + Size[1]) * 256 + Size[0];
    case FilKnd of
      1: begin
        ReadBlock(PosBlk, Dat);
        BlockWrite(Out, Dat, BlockSize, Err);
        if Err <> BlockSize then begin
          raise EFSIOError.Create('');
        end;
      end;
      2: begin
        ReadBlock(PosBlk, Ent);
        for i := 0 to integer(SizBlk) - 2 do begin
          ReadBlock(Ent.raw[i] + 256 * Ent.raw[i + (BlockSize div 2)], Dat);
          BlockWrite(Out, Dat, BlockSize, Err);
          if Err <> BlockSize then begin
            raise EFSIOError.Create('');
          end;
        end;
      end;
      3: begin
        ReadBlock(PosBlk, Ent1);
        bs := 1 + (Siz + (256 * BlockSize - 1)) div (256 * BlockSize);
        j := -1;
        for i := 0 to integer(SizBlk) - bs - 1 do begin
          Ps := i mod 256;
          if Ps = 0 then begin
            Inc(j);
            ReadBlock(Ent1.raw[j] + 256 * Ent1.raw[j + (BlockSize div 2)], Ent);
          end;
          ReadBlock(Ent.raw[Ps] + 256 * Ent.raw[Ps + (BlockSize div 2)], Dat);
          BlockWrite(Out, Dat, BlockSize, Err);
          if Err <> BlockSize then begin
            raise EFSIOError.Create('');
          end;
        end;
      end;
    end;
  end;
  Seek(Out, Siz);
  Truncate(Out);
  System.Close(Out);
end;

procedure TProDosDirectory.ExportDir(const OutDir: string);
var
  Buf: TBlock;
  Lnk: array[0..1] of uint16 Absolute Buf;
  Itm: PProDosItem;
  Pos: uint16;
  i: uint16;
  Name: string;
  Kind: byte;
  SubDir: TProDosDirectory;
  SubPath: string;
begin
  ForceDirectories(OutDir);
  Pos := 4;
  with TProDosVolume(Volume) do begin
    ReadBlock(DirBlk, Buf);
    Move(Buf.raw[4], FDirInfo, SizeOf(FDirInfo));
    i := 0;
    while i < Info.NumItem do begin
      if Pos + Info.ItmLen > BlockSize then begin
        if Lnk[1] = 0 then begin
          break;
        end;
        Pos := 4;
        ReadBlock(Lnk[1], Buf);
      end;
      Itm := @Buf.raw[Pos];
      Kind := (Itm^.KndLen and $F0) shr 4;
      case Kind of
        1..3: begin
          Name := IncludeTrailingPathDelimiter(OutDir) + LocalName(PProDosFileItem(Itm), OutDir);
          ExportFile(Itm^, Name);
          Inc(i);
        end;
        $D: begin
          Name := ProDos.GetName(Itm);
          SubPath := IncludeTrailingPathDelimiter(OutDir) + Name;
          SubDir := TProDosDirectory.Create(TProDosVolume(Volume), PProDosFileItem(Itm)^.PosBlk);
          try
            SubDir.ExportDir(SubPath);
          finally
            SubDir.Free;
          end;
          Inc(i);
        end;
        $E, $F: begin
        end;
        0: begin
        end;
        else begin
          Inc(i);
        end;
      end;
      Inc(Pos, Info.ItmLen);
    end;
  end;
end;

procedure TProDosDirectory.ImportFile(const InName: string);
var
  Inp: file;
  Item: TProDosFileItem;
  Nam, Base, Suffix: string;
  Ext: string;
  Siz: longint;
  i, j, N: integer;
  Err: integer;
  Pos, Blk, NewBlk: uint16;
  Knd: uint8;
  Tmp: TProDosItem;
  Ent, Ent1: TBlock;
  Buf: TBlock;
  Lnk: array[0..1] of uint16 Absolute Buf;
begin
  if not FileExists(InName) then begin
    exit;
  end;
  Nam := UpperCase(ExtractFileName(InName));
  if Length(Nam) > 15 then begin
    SetLength(Nam, 15);
  end;
  for i := 1 to Length(Nam) do begin
    if not (Nam[i] in ['A'..'Z', '0'..'9', '.']) then begin
      Nam[i] := '.';
    end;
  end;
  if Nam = '' then begin
    Nam := 'FILE';
  end;
  if not (Nam[1] in ['A'..'Z']) then begin
    Nam[1] := 'A';
  end;
  (* make the name unique inside this directory *)
  if FindItemByName(Nam, Tmp) then begin
    Base := Nam;
    if Length(Base) > 7 then begin
      SetLength(Base, 7);
    end;
    N := 0;
    repeat
      Inc(N);
      Suffix := IntToStr(N);
      Nam := Base;
      if Length(Nam) + Length(Suffix) > 15 then begin
        SetLength(Nam, 15 - Length(Suffix));
      end;
      Nam := Nam + Suffix;
    until not FindItemByName(Nam, Tmp);
  end;
  Ext := ExtractFileExt(InName);
  Assign(Inp, InName);
  Reset(Inp, 1);
  Siz := FileSize(Inp);
  with TProDosVolume(Volume) do begin
    if Siz <= BlockSize then begin
      Knd := 1;
    end
    else if Siz <= 256 * BlockSize then begin
      Knd := 2;
    end
    else begin
      Knd := 3;
    end;
    with Item do begin
      Kind := Ext2Knd(Ext);
      KndLen := Knd * 16 + Length(Nam);
      FillChar(FileName, 15, 0);
      for i := 1 to Length(Nam) do begin
        Nam[i] := UpCase(Nam[i]);
        if Nam[i] in ['A'..'Z', '0'..'9', '.'] then begin
          FileName[i] := Nam[i];
        end
        else begin
          FileName[i] := '.';
        end;
      end;
      PosBlk := VBM.GetFreeBlock;
      VBM.MarkBlock(PosBlk, False);
      case Knd of
        1: begin
          SizBlk := 1;
        end;
        2: begin
          SizBlk := 1 + (Siz + (BlockSize - 1)) div BlockSize;
        end;
        3: begin
          SizBlk := (Siz + (BlockSize - 1)) div BlockSize;
          SizBlk := 1 + SizBlk + (SizBlk + 255) div 256;
        end;
      end;
      Size[0] := Siz and $FF;
      Size[1] := (Siz shr 8) and $FF;
      Size[2] := Siz shr 16;
      VerPro := 0;
      MinPro := 0;
      Access := af_Delete + af_Rename + af_Write + af_Read;
      if Kind = $FF then begin
        AuxBit := $2000;
      end
      else begin
        AuxBit := 0;
      end;
      CreaDate := ConvertDate(Now);
      ModiDate := CreaDate;
      ReadBlock(DirBlk, Buf);
      Inc(PProDosDirItem(@Buf.raw[4])^.NumItem);
      Inc(FDirInfo.NumItem);
      WriteBlock(DirBlk, Buf);
      Pos := 4;
      Blk := DirBlk;
      repeat
        if Pos + Info.ItmLen > BlockSize then begin
          Pos := 4;
          if Lnk[1] = 0 then begin (* make new dir blk *)
            NewBlk := VBM.GetFreeBlock;
            VBM.MarkBlock(NewBlk, False);
            Lnk[1] := NewBlk;
            WriteBlock(Blk, Buf);
            FillChar(Buf, SizeOf(Buf), 0);
            Lnk[0] := Blk;
            Lnk[1] := 0;
            Blk := NewBlk;
          end
          else begin
            Blk := Lnk[1];
            ReadBlock(Blk, Buf);
          end;
        end;
        if (PProDosFileItem(@Buf.raw[Pos])^.KndLen and $F0) = 0 then begin
          NumBlk := DirBlk;
          PProDosFileItem(@Buf.raw[Pos])^ := Item;
          WriteBlock(Blk, Buf);
          break;
        end;
        Inc(Pos, Info.ItmLen);
      until False;
      case KndLen shr 4 of
        1: begin
          FillChar(Buf, BlockSize, 0);
          BlockRead(Inp, Buf, Siz, Err);
          WriteBlock(PosBlk, Buf);
        end;
        2: begin
          FillChar(Ent, SizeOf(Ent), 0);
          for i := 0 to integer(SizBlk) - 2 do begin
            Blk := VBM.GetFreeBlock;
            VBM.MarkBlock(Blk, False);
            Ent.raw[i] := Lo(Blk);
            Ent.raw[i + (BlockSize div 2)] := Hi(Blk);
            BlockRead(Inp, Buf, BlockSize, Err);
            if Err <> BlockSize then begin
              FillChar(Buf.raw[Err], BlockSize - Err, 0);
            end;
            WriteBlock(Blk, Buf);
          end;
          WriteBlock(PosBlk, Ent);
        end;
        3: begin
          FillChar(Ent1, SizeOf(Ent1), 0);
          j := -1;
          NewBlk := 0;
          for i := 0 to ((Siz + (BlockSize - 1)) div BlockSize) - 1 do begin
            Pos := i mod 256;
            if Pos = 0 then begin
              if NewBlk <> 0 then begin
                WriteBlock(NewBlk, Ent);
              end;
              Inc(j);
              NewBlk := VBM.GetFreeBlock;
              VBM.MarkBlock(NewBlk, False);
              Ent1.raw[j] := Lo(NewBlk);
              Ent1.raw[j + (BlockSize div 2)] := Hi(NewBlk);
              FillChar(Ent, SizeOf(Ent), 0);
            end;
            Blk := VBM.GetFreeBlock;
            VBM.MarkBlock(Blk, False);
            Ent.raw[Pos] := Lo(Blk);
            Ent.raw[Pos + (BlockSize div 2)] := Hi(Blk);
            BlockRead(Inp, Buf, BlockSize, Err);
            if Err <> BlockSize then begin
              FillChar(Buf.raw[Err], BlockSize - Err, 0);
            end;
            WriteBlock(Blk, Buf);
          end;
          WriteBlock(NewBlk, Ent);
          WriteBlock(PosBlk, Ent1);
        end;
        else begin
          raise EFSFileError.Create('');
        end;
      end;
    end;
    System.Close(Inp);
    VBM.Save;
  end;
end;

procedure TProDosDirectory.ImportFiles(const InPath: string);
var
  Path, FileName: string;
  DirInfo: TSearchRec;
  DosError: integer;
begin
  Path := Trim(InPath);
  if Path = '' then begin
    raise EFSDirError.Create('No input path');
  end;
  if FileExists(Path) and not DirectoryExists(Path) then begin
    ImportFile(Path);
    TProDosVolume(Volume).VBM.Save;
    exit;
  end;
  if DirectoryExists(Path) then begin
    Path := IncludeTrailingPathDelimiter(Path) + '*';
  end;
  DosError := SysUtils.FindFirst(Path, faAnyFile and (not (faSysFile or faDirectory or faVolumeID)), DirInfo);
  try
    while DosError = 0 do begin
      with DirInfo do begin
        if (Name <> '.') and (Name <> '..') then begin
          FileName := IncludeTrailingPathDelimiter(ExtractFileDir(Path)) + Name;
          ImportFile(FileName);
        end;
      end;
      DosError := SysUtils.FindNext(DirInfo);
    end;
  finally
    SysUtils.FindClose(DirInfo);
    TProDosVolume(Volume).VBM.Save;
  end;
end;

procedure TProDosDirectory.ReplaceFileContent(const AName: string; Data: TMemoryStream; var Item: TProDosFileItem);
var
  Vol: TProDosVolume;
  Old: TProDosItem;
  Blk, Pos: uint16;
  Buf, Ent, Ent1: TBlock;
  Kind, i, j, DataBlocks, Chunks: integer;
  Siz, n: longint;
  DataBlk, IndexBlk: uint16;
begin
  if not FindItemEx(AName, Old, Blk, Pos) then begin
    raise EFSFileError.Create('File not found: ' + AName);
  end;
  Vol := TProDosVolume(Volume);
  FreeFileBlocks(PProDosFileItem(@Old)^);
  Siz := Data.Size;
  Data.Position := 0;
  if Siz <= BlockSize then begin
    Kind := 1;
  end
  else if Siz <= 256 * BlockSize then begin
    Kind := 2;
  end
  else begin
    Kind := 3;
  end;
  DataBlk := Vol.VBM.GetFreeBlock;
  Vol.VBM.MarkBlock(DataBlk, False);
  case Kind of
    1: begin
      FillChar(Buf, SizeOf(Buf), 0);
      Data.Read(Buf, BlockSize);
      Vol.WriteBlock(DataBlk, Buf);
      Item.PosBlk := DataBlk;
      Item.SizBlk := 1;
    end;
    2: begin
      DataBlocks := (Siz + BlockSize - 1) div BlockSize;
      FillChar(Ent, SizeOf(Ent), 0);
      for i := 0 to DataBlocks - 1 do begin
        IndexBlk := Vol.VBM.GetFreeBlock;
        Vol.VBM.MarkBlock(IndexBlk, False);
        Ent.raw[i] := Lo(IndexBlk);
        Ent.raw[i + (BlockSize div 2)] := Hi(IndexBlk);
        FillChar(Buf, SizeOf(Buf), 0);
        Data.Read(Buf, BlockSize);
        Vol.WriteBlock(IndexBlk, Buf);
      end;
      Vol.WriteBlock(DataBlk, Ent);
      Item.PosBlk := DataBlk;
      Item.SizBlk := 1 + DataBlocks;
    end;
    3: begin
      DataBlocks := (Siz + BlockSize - 1) div BlockSize;
      Chunks := (DataBlocks + 255) div 256;
      FillChar(Ent1, SizeOf(Ent1), 0);
      for j := 0 to Chunks - 1 do begin
        FillChar(Ent, SizeOf(Ent), 0);
        for i := 0 to 255 do begin
          if j * 256 + i >= DataBlocks then begin
            break;
          end;
          IndexBlk := Vol.VBM.GetFreeBlock;
          Vol.VBM.MarkBlock(IndexBlk, False);
          Ent.raw[i] := Lo(IndexBlk);
          Ent.raw[i + (BlockSize div 2)] := Hi(IndexBlk);
          FillChar(Buf, SizeOf(Buf), 0);
          Data.Read(Buf, BlockSize);
          Vol.WriteBlock(IndexBlk, Buf);
        end;
        IndexBlk := Vol.VBM.GetFreeBlock;
        Vol.VBM.MarkBlock(IndexBlk, False);
        Ent1.raw[j] := Lo(IndexBlk);
        Ent1.raw[j + (BlockSize div 2)] := Hi(IndexBlk);
        Vol.WriteBlock(IndexBlk, Ent);
      end;
      Vol.WriteBlock(DataBlk, Ent1);
      Item.PosBlk := DataBlk;
      Item.SizBlk := 1 + DataBlocks + Chunks;
    end;
  end;
  Item.KndLen := (Kind shl 4) or (Item.KndLen and $0F);
  Item.Size[0] := Siz and $FF;
  Item.Size[1] := (Siz shr 8) and $FF;
  Item.Size[2] := (Siz shr 16) and $FF;
  Item.ModiDate := ConvertDate(Now);
  Item.NumBlk := DirBlk;
  Vol.ReadBlock(Blk, Buf);
  PProDosFileItem(@Buf.raw[Pos])^ := Item;
  Vol.WriteBlock(Blk, Buf);
  Vol.VBM.Save;
end;

procedure TProDosDirectory.RenameItem(const OldName, NewName: string);
var
  OldNm, NewNm: string;
  Item, Tmp: TProDosItem;
  Blk, Pos: uint16;
  Buf, SubBuf: TBlock;
  Kind: byte;
  SubBlk: uint16;
begin
  OldNm := UpperCase(Trim(OldName));
  NewNm := UpperCase(Trim(NewName));
  if not ValidName(NewNm) then begin
    raise EFSDirError.Create('Invalid ProDOS name: ' + NewName);
  end;
  if not FindItemEx(OldNm, Item, Blk, Pos) then begin
    raise EFSDirError.Create('Entry not found: ' + OldName);
  end;
  if OldNm <> NewNm then begin
    if FindItemByName(NewNm, Tmp) then begin
      raise EFSDirError.Create('Name already exists: ' + NewNm);
    end;
  end;
  Kind := (Item.KndLen and $F0) shr 4;
  if Kind = $F then begin
    raise EFSDirError.Create('Cannot rename the volume header');
  end;
  with TProDosVolume(Volume) do begin
    ReadBlock(Blk, Buf);
    ProDos.SetName(PProDosItem(@Buf.raw[Pos]), NewNm);
    if Kind = $D then begin
      SubBlk := PProDosFileItem(@Buf.raw[Pos])^.PosBlk;
    end
    else begin
      SubBlk := 0;
    end;
    WriteBlock(Blk, Buf);
    if SubBlk <> 0 then begin
      ReadBlock(SubBlk, SubBuf);
      ProDos.SetName(PProDosItem(@SubBuf.raw[4]), NewNm);
      WriteBlock(SubBlk, SubBuf);
    end;
  end;
end;

procedure TProDosDirectory.DeleteItem(const Name: string);
var
  Item: TProDosItem;
  Blk, Pos: uint16;
  Buf, SubBuf: TBlock;
  Kind: byte;
  CurBlk, Nxt: uint16;
begin
  if not FindItemEx(Name, Item, Blk, Pos) then begin
    raise EFSDirError.Create('Entry not found: ' + Name);
  end;
  Kind := (Item.KndLen and $F0) shr 4;
  if Kind = $F then begin
    raise EFSDirError.Create('Cannot delete the volume header');
  end;
  with TProDosVolume(Volume) do begin
    if Kind = $D then begin
      CurBlk := PProDosFileItem(@Item)^.PosBlk;
      if CurBlk = 0 then begin
        raise EFSDirError.Create('Invalid subdirectory');
      end;
      ReadBlock(CurBlk, SubBuf);
      if PProDosDirItem(@SubBuf.raw[4])^.NumItem <> 0 then begin
        raise EFSDirError.Create('Directory not empty: ' + Name);
      end;
      while CurBlk <> 0 do begin
        ReadBlock(CurBlk, SubBuf);
        Nxt := PProDosChain(@SubBuf)^.NxtBlk;
        if not VBM.IsFreeBlock(CurBlk) then begin
          VBM.MarkBlock(CurBlk, True);
        end;
        CurBlk := Nxt;
      end;
    end
    else begin
      FreeFileBlocks(PProDosFileItem(@Item)^);
    end;
    ReadBlock(Blk, Buf);
    PProDosItem(@Buf.raw[Pos])^.KndLen := 0;
    WriteBlock(Blk, Buf);
    ChangeNumItem(-1);
    VBM.Save;
  end;
end;

constructor TProDosFile.Create(ADirectory: TFSDirectory; const AInfo: TProDosFileItem);
begin
  inherited Create(ADirectory);
  FVolume := ADirectory.Volume;
  FFileInfo := AInfo;
end;

destructor TProDosFile.Destroy;
begin
  if FData <> nil then begin
    FData.Free;
    FData := nil;
  end;
  inherited Destroy;
end;

function TProDosFile.GetFileSize: longint;
begin
  if FData <> nil then begin
    Result := FData.Size;
  end
  else begin
    Result := ProDosFileSizeOf(@FFileInfo);
  end;
end;

procedure TProDosFile.LoadContents;
var
  Dat, Ent, Ent1: TBlock;
  Siz, i, j, DataBlocks, n, Remaining: longint;
  Fk: integer;
  BlkPtr: uint16;
begin
  FData.Size := 0;
  FData.Position := 0;
  Siz := ProDosFileSizeOf(@FFileInfo);
  Fk := (FFileInfo.KndLen and $F0) shr 4;
  case Fk of
    1: begin
      if (FFileInfo.PosBlk <> 0) and (Siz > 0) then begin
        TProDosVolume(Volume).ReadBlock(FFileInfo.PosBlk, Dat);
        if Siz > BlockSize then begin
          Siz := BlockSize;
        end;
        FData.Write(Dat, Siz);
      end;
    end;
    2: begin
      Remaining := Siz;
      if (FFileInfo.PosBlk <> 0) and (Remaining > 0) then begin
        TProDosVolume(Volume).ReadBlock(FFileInfo.PosBlk, Ent);
        for i := 0 to integer(FFileInfo.SizBlk) - 2 do begin
          if Remaining <= 0 then begin
            break;
          end;
          BlkPtr := Ent.raw[i] + 256 * Ent.raw[i + (BlockSize div 2)];
          if BlkPtr = 0 then begin
            FillChar(Dat, SizeOf(Dat), 0);
          end
          else begin
            TProDosVolume(Volume).ReadBlock(BlkPtr, Dat);
          end;
          n := Remaining;
          if n > BlockSize then begin
            n := BlockSize;
          end;
          FData.Write(Dat, n);
          Dec(Remaining, n);
        end;
      end;
    end;
    3: begin
      Remaining := Siz;
      DataBlocks := (Siz + BlockSize - 1) div BlockSize;
      if (FFileInfo.PosBlk <> 0) and (DataBlocks > 0) then begin
        TProDosVolume(Volume).ReadBlock(FFileInfo.PosBlk, Ent1);
        j := -1;
        for i := 0 to DataBlocks - 1 do begin
          if Remaining <= 0 then begin
            break;
          end;
          if (i mod 256) = 0 then begin
            Inc(j);
            BlkPtr := Ent1.raw[j] + 256 * Ent1.raw[j + (BlockSize div 2)];
            if BlkPtr = 0 then begin
              FillChar(Ent, SizeOf(Ent), 0);
            end
            else begin
              TProDosVolume(Volume).ReadBlock(BlkPtr, Ent);
            end;
          end;
          BlkPtr := Ent.raw[i mod 256] + 256 * Ent.raw[(i mod 256) + (BlockSize div 2)];
          if BlkPtr = 0 then begin
            FillChar(Dat, SizeOf(Dat), 0);
          end
          else begin
            TProDosVolume(Volume).ReadBlock(BlkPtr, Dat);
          end;
          n := Remaining;
          if n > BlockSize then begin
            n := BlockSize;
          end;
          FData.Write(Dat, n);
          Dec(Remaining, n);
        end;
      end;
    end;
  end;
  FData.Position := 0;
end;

procedure TProDosFile.StoreContents;
begin
  if not (Directory is TProDosDirectory) then begin
    raise EFSFileError.Create('File has no parent directory');
  end;
  TProDosDirectory(Directory).ReplaceFileContent(Name, FData, FFileInfo);
end;

procedure TProDosFile.Open;
var
  Itm: TProDosItem;
  Fk: integer;
begin
  if FData <> nil then begin
    exit;
  end;
  if not (Directory is TProDosDirectory) then begin
    raise EFSFileError.Create('File has no parent directory');
  end;
  if not TProDosDirectory(Directory).FindItemByName(Name, Itm) then begin
    raise EFSFileError.Create('File not found: ' + Name);
  end;
  FFileInfo := PProDosFileItem(@Itm)^;
  Fk := (FFileInfo.KndLen and $F0) shr 4;
  if (Fk < 1) or (Fk > 3) then begin
    raise EFSFileError.Create('Not a file: ' + Name);
  end;
  FData := TMemoryStream.Create;
  try
    LoadContents;
  except
    FData.Free;
    FData := nil;
    raise;
  end;
  FModified := False;
  FilePosition := 0;
end;

procedure TProDosFile.Rename(const NewName: string);
var
  Itm: TProDosItem;
begin
  if not (Directory is TProDosDirectory) then begin
    raise EFSFileError.Create('File has no parent directory');
  end;
  TProDosDirectory(Directory).RenameItem(Name, NewName);
  if TProDosDirectory(Directory).FindItemByName(NewName, Itm) then begin
    FFileInfo := PProDosFileItem(@Itm)^;
  end;
end;

procedure TProDosFile.Delete;
begin
  if not (Directory is TProDosDirectory) then begin
    raise EFSFileError.Create('File has no parent directory');
  end;
  TProDosDirectory(Directory).DeleteItem(Name);
end;

procedure TProDosFile.Read(var Buf; Size: integer);
var
  P: pbyte;
  Avail: integer;
begin
  if Size <= 0 then begin
    exit;
  end;
  if FData = nil then begin
    Open;
  end;
  P := @Buf;
  FillChar(P^, Size, 0);
  Avail := FData.Size - FilePosition;
  if Avail < 0 then begin
    Avail := 0;
  end;
  if Avail > Size then begin
    Avail := Size;
  end;
  if Avail > 0 then begin
    FData.Position := FilePosition;
    FData.ReadBuffer(P^, Avail);
  end;
  FilePosition := FilePosition + Avail;
end;

procedure TProDosFile.Write(var Buf; Size: integer);
begin
  if Size <= 0 then begin
    exit;
  end;
  if FData = nil then begin
    Open;
  end;
  FData.Position := FilePosition;
  FData.WriteBuffer(Buf, Size);
  FilePosition := FData.Position;
  FModified := True;
end;

procedure TProDosFile.Truncate;
begin
  if FData = nil then begin
    Open;
  end;
  if FilePosition < 0 then begin
    FilePosition := 0;
  end;
  if FilePosition < FData.Size then begin
    FData.Size := FilePosition;
    FModified := True;
  end;
end;

procedure TProDosFile.Close;
begin
  if FData = nil then begin
    exit;
  end;
  try
    if FModified then begin
      StoreContents;
    end;
  finally
    FData.Free;
    FData := nil;
    FModified := False;
  end;
end;

function TProDosFile.GetName: string;
begin
  Result := ProDos.GetName(@FFileInfo);
end;

begin
  if (SizeOf(integer) < 4) then begin
    Halt(1);
  end;
end.
