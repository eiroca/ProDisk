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
  FileSys, ProDos, SysUtils;

type

  EFSVBMError = class(EFSError);
  EFSNoFreeBlk = class(EFSVBMError);
  EFSBadBlkMrk = class(EFSVBMError);

type

  TBlock = array[0..BlockSize - 1] of uint8;

  TProDosVolume = class;
  TProDosVolumeInfo = class;

  TVBM = class
  private
    Volume: TProDosVolume;
    VBMBlk: integer;
    Size: integer;
    TotalBlk: integer;
    FreeBlk: integer;
    LastBlk: integer;
    Map: array[0..8191] of uint8;
    Changed: boolean;
  protected
    function SeekBitBlock2(Blk: uint16; var Pos: uint16; var Msk: uint8): boolean;
  public
    (* Volume BitMap functions *)
    constructor Create(aVolume: TProDosVolume);
    procedure Read;
    procedure Write;
    function IsFreeBlock(Blk: uint16): boolean;
    procedure MarkBlock(Blk: uint16; Free: boolean);
    function GetFreeBlock: uint16;
  end;

  TProDosVolume = class(TFSVolume)
  private
    FFile: file;
    FRootBlock: uint16;
    FVBM: TVBM;
    FInfo: TProDosVolumeInfo;
  protected
    procedure SetRootBlock(aBlock: uint16);
  public
    property RootBlock: uint16 read FRootBlock write SetRootBlock;
    property VBM: TVBM read FVBM;
    property Header: TProDosVolumeInfo read FInfo;
  public
    (* disk functions *)
    constructor Create;
    procedure ReadBlock(BlkNum: uint16; var Block: TBlock);
    procedure WriteBlock(BlkNum: uint16; var Block: TBlock);
    procedure Open; override;
    function GetRoot: TFSDirectory; override;
    procedure Close; override;
  end;

  TProDosVolumeInfo = class(TFSEntry)
  private
    FVolInfo: TProDosVolItem;
  public
    property Info: TProDosVolItem read FVolInfo;
  protected
    function GetName: string; override;
  public
    constructor Create(aVolume: TProDosVolume);
    procedure Rename(const NewName: string); override;
    procedure Delete; override;
    procedure Load;
    procedure Save;
  end;

  TProDosDirectory = class(TFSDirectory)
  protected
    FDirInfo: TProDosDirItem;
    FDirBlk: uint16;
  public
    property Info: TProDosDirItem read FDirInfo;
    property DirBlk: uint16 read FDirBlk;
  protected
    function GetName: string; override;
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
    function FindItemByName(Name: string; var Item: TProDosItem): boolean;
    procedure ExportFile(var Item: TProDosItem; const OutName: string);
    procedure ExportDir;
    procedure ImportFile(const InName: string);
    procedure ImportFiles;
  end;

  TProDosFile = class(TFSFile)
  protected
    FFileInfo: TProDosFileItem;
  public
    property Info: TProDosFileItem read FFileInfo;
  protected
    function GetFileSize: longint; override;
    function GetName: string; override;
  public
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

constructor TVBM.Create(aVolume: TProDosVolume);
begin
  Volume := aVolume;
  VBMBlk := Volume.Header.Info.VBMBlk;
  TotalBlk := Volume.Header.Info.TotalBlk;
  Size := (TotalBlk + (BlockSize * 8) - 1) div (BlockSize * 8);
  Read;
end;

procedure TVBM.Read;
var
  Block: TBlock;
  i, j, k: integer;
  Blk: longint;
  Pos: integer;
begin
  FillChar(Map, SizeOf(Map), 0);
  FreeBlk := 0;
  LastBlk := 0;
  Changed := False;
  for i := VBMBlk to VBMBlk + Size - 1 do begin
    Volume.ReadBlock(i, Block);
    Move(Block, Map[(i - VBMBlk) * BlockSize], BlockSize);
  end;
  Blk := 0;
  Pos := 0;
  for i := 0 to TotalBlk - 1 do begin
    if (Map[Blk] and BitMask[Pos]) <> 0 then begin
      Inc(FreeBlk);
      if (LastBlk = 0) then begin
        LastBlk := i;
      end;
    end;
    Inc(Pos);
    if (Pos = 8) then begin
      Inc(Blk);
      Pos := 0;
    end;
  end;
end;

procedure TVBM.Write;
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
      if Blk < LastBlk then begin
        LastBlk := Blk;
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

function TVBM.SeekBitBlock2(Blk: uint16; var Pos: uint16; var Msk: uint8): boolean;
begin
  Pos := Blk shr 3;
  Msk := BitMask[Blk and $07];
  Result := (Map[Pos] and Msk) <> 0;
end;

function TVBM.GetFreeBlock: uint16;
var
  i: uint16;
begin
  if TotalBlk = 0 then begin
    raise EFSNoFreeBlk.Create('');
  end;
  for i := LastBlk to TotalBlk - 1 do begin
    if IsFreeBlock(i) then begin
      LastBlk := i;
      GetFreeBlock := i;
      exit;
    end;
  end;
  raise EFSNoFreeBlk.Create('');
end;

constructor TProDosVolume.Create;
begin
  FRootBlock := ProDos.RootBlock;
  FVBM := nil;
  FInfo := nil;
end;

procedure TProDosVolume.SetRootBlock(ABlock: uint16);
begin
  CheckActive(False);
  FRootBlock := ABlock;
end;

procedure TProDosVolume.Open;
begin
  Assign(FFile, FileName);
  if FileExists(FileName) then begin
    Reset(FFile, 1);
  end
  else begin
    Rewrite(FFile, 1);
  end;
  FInfo := TProDosVolumeInfo.Create(Self);
  FInfo.Load;
  FVBM := TVBM.Create(Self);
end;

function TProDosVolume.GetRoot: TFSDirectory;
begin
  Result := TProDosDirectory.Create(Self, RootBlock);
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
    FVBM.Write;
    FVBM.Free;
    FVBM := nil;
  end;
  if FInfo <> nil then begin
    FInfo.Free;
    FInfo := nil;
  end;
  CloseFile(FFile);
end;

constructor TProDosVolumeInfo.Create(aVolume: TProDosVolume);
begin
  FVolume := aVolume;
  FillChar(FVolInfo, SizeOf(FVolInfo), 0);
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
    ReadBlock(RootBlock, Block);
    Move(Block[4], FVolInfo, Sizeof(FVolInfo));
  end;
end;

procedure TProDosVolumeInfo.Save;
var
  Block: TBlock;
begin
  with TProDosVolume(Volume) do begin
    ReadBlock(RootBlock, Block);
    Move(FVolInfo, Block[4], Sizeof(FVolInfo));
    WriteBlock(RootBlock, Block);
  end;
end;

constructor TProDosDirectory.Create(AVolume: TProDosVolume; ABlock: uint16);
var
  Buf: TBlock;
begin
  inherited Create(AVolume);
  FDirBlk := ABlock;
  with TProDosVolume(Volume) do begin
    ReadBlock(DirBlk, Buf);
    Move(Buf[4], FDirInfo, SizeOf(FDirInfo));
  end;
end;

function TProDosDirectory.GetName: string;
begin
  Result := ProDos.GetName(@FDirInfo);
end;

procedure TProDosDirectory.Rename(const NewName: string);
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosDirectory.Delete;
begin
  raise EFSError.Create('N/A');
end;

function TProDosDirectory.FindFirst(var SearchRec: TObject): TFSEntry;
begin
  raise EFSError.Create('N/A');
end;

function TProDosDirectory.FindNext(var SearchRec: TObject): TFSEntry;
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosDirectory.FindClose(var SearchRec: TObject);
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosDirectory.MkDir(const DirName: string);
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosDirectory.CdDir(const DirName: string);
begin
  raise EFSError.Create('N/A');
end;

function TProDosDirectory.NewFile(const FileName: string): TFSFile;
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosDirectory.CdUp;
var
  Buf: TBlock;
  Lnk: PProDosChain;
begin
  if ((Info.KndLen and $F0) = $E0) then begin
    FDirBlk := Info.PrntBlk;
    Lnk := PProDosChain(@Buf);
    with TProDosVolume(Volume) do begin
      repeat
        ReadBlock(DirBlk, Buf);
        if Lnk^.PrvBlk <> 0 then begin
          FDirBlk := Lnk^.PrvBlk;
        end;
      until Lnk^.PrvBlk = 0;
      Move(Buf[4], FDirInfo, SizeOf(FDirInfo));
    end;
  end;
end;

function TProDosDirectory.FindItemByName(Name: string; var Item: TProDosItem): boolean;
var
  Buf: TBlock;
  Lnk: PProDosChain;
  Itm: PProDosItem;
  Pos: uint16;
  i: uint16;
  Nm: string;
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
      Itm := @Buf[Pos];
      if (Itm^.KndLen and $F0) <> 0 then begin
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
          ReadBlock(Ent[i] + 256 * Ent[i + (BlockSize div 2)], Dat);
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
            ReadBlock(Ent1[j] + 256 * Ent1[j + (BlockSize div 2)], Ent);
          end;
          ReadBlock(Ent[Ps] + 256 * Ent[Ps + (BlockSize div 2)], Dat);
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

procedure TProDosDirectory.ExportDir;
var
  Buf: TBlock;
  Lnk: array[0..1] of uint16 Absolute Buf;
  Itm: PProDosItem;
  Pos: uint16;
  i: uint16;
  Name: string;
begin
  Pos := 4;
  with TProDosVolume(Volume) do begin
    ReadBlock(DirBlk, Buf);
    Move(Buf[4], FDirInfo, SizeOf(FDirInfo));
    i := 0;
    while i < Info.NumItem do begin
      if Pos + Info.ItmLen > BlockSize then begin
        if Lnk[1] = 0 then begin
          break;
        end;
        Pos := 4;
        ReadBlock(Lnk[1], Buf);
      end;
      Itm := @Buf[Pos];
      case (Itm^.KndLen and $F0) shr 4 of
        1..3: begin
          Name := MsDosName(PProDosFileItem(Itm));
          ExportFile(Itm^, Name);
          Inc(i);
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
  Nam: string;
  Ext: string;
  Siz: longint;
  i, j: integer;
  Err: integer;
  Pos, Blk, NewBlk: uint16;
  Knd: uint8;
  Year, Month, Day: uint16;
  hh, mm, se, ms: uint16;
  Ent, Ent1: TBlock;
  Buf: TBlock;
  Lnk: array[0..1] of uint16 Absolute Buf;
begin
  if not FileExists(InName) then begin
    exit;
  end;
  Nam := ExtractFileName(InName);
  if Length(Nam) > 15 then begin
    SetLength(Nam, 15);
  end;
  Ext := ExtractFileExt(InName);
  Assign(Inp, InName);
  Reset(Inp, 1);
  Siz := FileSize(Inp);
  with TProDosVolume(Volume) do begin
    if Siz < BlockSize then begin
      Knd := 1;
    end
    else if Siz < 256 * BlockSize then begin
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
      DecodeDate(Now, Year, Month, Day);
      DecodeTime(Now, hh, mm, se, ms);
      CreaDate[0] := ((Year - 1900) mod 127) shl 9 + Month shl 5 + Day;
      CreaDate[1] := hh shl 8 + mm;
      ModiDate := CreaDate;
      ReadBlock(DirBlk, Buf);
      Inc(PProDosDirItem(@Buf[4])^.NumItem);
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
        if (PProDosFileItem(@Buf[Pos])^.KndLen and $F0) = 0 then begin
          NumBlk := DirBlk;
          PProDosFileItem(@Buf[Pos])^ := Item;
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
            Ent[i] := Lo(Blk);
            Ent[i + (BlockSize div 2)] := Hi(Blk);
            BlockRead(Inp, Buf, BlockSize, Err);
            if Err <> BlockSize then begin
              FillChar(Buf[Err], BlockSize - Err, 0);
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
              Ent1[j] := Lo(NewBlk);
              Ent1[j + (BlockSize div 2)] := Hi(NewBlk);
              FillChar(Ent, SizeOf(Ent), 0);
            end;
            Blk := VBM.GetFreeBlock;
            VBM.MarkBlock(Blk, False);
            Ent[Pos] := Lo(Blk);
            Ent[Pos + (BlockSize div 2)] := Hi(Blk);
            BlockRead(Inp, Buf, BlockSize, Err);
            if Err <> BlockSize then begin
              FillChar(Buf[Err], BlockSize - Err, 0);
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
  end;
end;

procedure TProDosDirectory.ImportFiles;
var
  DirInfo: TSearchRec;
  DosError: integer;
begin
  DosError := SysUtils.FindFirst('*.*', faAnyFile and (not (faSysFile or faDirectory or faVolumeID)), DirInfo);
  while DosError = 0 do begin
    with DirInfo do begin
      ImportFile(Name);
    end;
    SysUtils.FindNext(DirInfo);
  end;
  SysUtils.FindClose(DirInfo);
  TProDosVolume(Volume).VBM.Write;
end;

function TProDosFile.GetFileSize: longint;
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosFile.Open;
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosFile.Rename(const NewName: string);
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosFile.Delete;
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosFile.Read(var Buf; Size: integer);
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosFile.Write(var Buf; Size: integer);
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosFile.Truncate;
begin
  raise EFSError.Create('N/A');
end;

procedure TProDosFile.Close;
begin
  raise EFSError.Create('N/A');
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
